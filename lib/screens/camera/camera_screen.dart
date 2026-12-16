import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/photo/photo_service.dart';

/// Écran caméra : aperçu en direct, flash, zoom (pincement ou curseur),
/// mise au point au toucher et cadre pour placer la feuille.
///
/// Renvoie (Navigator.pop) le chemin de la photo enregistrée, ou null.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  CameraController? _controller;
  String? _error;
  bool _busy = false;

  FlashMode _flash = FlashMode.off;
  double _zoom = 1, _minZoom = 1, _maxZoom = 1, _baseZoom = 1;
  Offset? _focusPoint; // position du dernier toucher (affichage)

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  /// La caméra doit être libérée quand l'app passe en arrière-plan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller = null;
      c.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed) {
      _start(_cameras[_cameraIndex]);
    }
  }

  Future<void> _init() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'Aucune caméra trouvée sur cet appareil.');
        return;
      }
      // Caméra arrière par défaut.
      final back = _cameras
          .indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _cameraIndex = back < 0 ? 0 : back;
      await _start(_cameras[_cameraIndex]);
    } on CameraException catch (e) {
      setState(() => _error = _message(e));
    }
  }

  Future<void> _start(CameraDescription description) async {
    final old = _controller;
    _controller = null;
    await old?.dispose();

    final c = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await c.initialize();
      _minZoom = await c.getMinZoomLevel();
      _maxZoom = await c.getMaxZoomLevel();
      if (_maxZoom > 8) _maxZoom = 8; // au-delà, l'image est trop floue
      _zoom = _minZoom;
      try {
        await c.setFlashMode(_flash);
      } on CameraException {
        _flash = FlashMode.off; // caméra sans flash (souvent l'avant)
      }
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _error = null;
      });
    } on CameraException catch (e) {
      await c.dispose();
      if (mounted) setState(() => _error = _message(e));
    }
  }

  String _message(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
      case 'CameraAccessRestricted':
        return 'L’accès à la caméra est refusé.\n'
            'Autorisez-le dans Réglages > Applications > PlantDoctor AI > Autorisations.';
      default:
        return 'Impossible d’ouvrir la caméra (${e.description ?? e.code}).';
    }
  }

  // ---------- Flash ----------

  static const _flashCycle = [
    FlashMode.off,
    FlashMode.auto,
    FlashMode.always,
    FlashMode.torch,
  ];

  IconData get _flashIcon => switch (_flash) {
        FlashMode.off => Icons.flash_off,
        FlashMode.auto => Icons.flash_auto,
        FlashMode.always => Icons.flash_on,
        FlashMode.torch => Icons.highlight,
      };

  String get _flashLabel => switch (_flash) {
        FlashMode.off => 'Flash désactivé',
        FlashMode.auto => 'Flash automatique',
        FlashMode.always => 'Flash activé',
        FlashMode.torch => 'Lampe allumée',
      };

  Future<void> _toggleFlash() async {
    final c = _controller;
    if (c == null) return;
    final next =
        _flashCycle[(_flashCycle.indexOf(_flash) + 1) % _flashCycle.length];
    try {
      await c.setFlashMode(next);
      HapticFeedback.selectionClick();
      setState(() => _flash = next);
      _toast(_flashLabel);
    } on CameraException {
      _toast('Pas de flash sur cette caméra');
    }
  }

  // ---------- Zoom ----------

  Future<void> _setZoom(double value) async {
    final c = _controller;
    if (c == null) return;
    final z = value.clamp(_minZoom, _maxZoom).toDouble();
    if ((z - _zoom).abs() < 0.01) return;
    setState(() => _zoom = z);
    try {
      await c.setZoomLevel(z);
    } on CameraException {
      // Ignoré : certains appareils refusent des niveaux intermédiaires.
    }
  }

  // ---------- Mise au point ----------

  Future<void> _focusAt(Offset local, Size size) async {
    final c = _controller;
    if (c == null) return;
    final p = Offset(local.dx / size.width, local.dy / size.height);
    setState(() => _focusPoint = local);
    try {
      await c.setFocusPoint(p);
      await c.setExposurePoint(p);
    } on CameraException {
      // Mise au point manuelle non supportée : sans importance.
    }
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _focusPoint = null);
    });
  }

  // ---------- Prise de vue ----------

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || _busy || c.value.isTakingPicture) return;
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    try {
      final shot = await c.takePicture();
      // La lampe ne doit pas rester allumée après la photo.
      if (_flash == FlashMode.torch) await c.setFlashMode(FlashMode.off);
      final path = await PhotoService.persistCroppedToFrame(shot.path);
      if (mounted) Navigator.pop(context, path);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _toast('Échec de la photo : $e');
      }
    }
  }

  Future<void> _openGallery() async {
    try {
      final path = await PhotoService.pickFromGallery();
      if (path != null && mounted) Navigator.pop(context, path);
    } catch (e) {
      _toast("Impossible d'ouvrir la galerie : $e");
    }
  }

  Future<void> _systemCamera() async {
    try {
      final path = await PhotoService.takeWithSystemCamera();
      if (path != null && mounted) Navigator.pop(context, path);
    } catch (e) {
      _toast("Impossible d'ouvrir l'appareil photo : $e");
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    HapticFeedback.selectionClick();
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _start(_cameras[_cameraIndex]);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(msg), duration: const Duration(milliseconds: 1200)));
  }

  // ---------- Interface ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Photo de la feuille'),
        actions: [
          if (_controller != null)
            IconButton(
              key: const Key('camera-flash'),
              tooltip: _flashLabel,
              icon: Icon(_flashIcon),
              onPressed: _toggleFlash,
            ),
        ],
      ),
      body: SafeArea(
        child: _error != null
            ? _errorView()
            : Column(
                children: [
                  Expanded(child: _preview()),
                  _zoomBar(),
                  _bottomBar(),
                ],
              ),
      ),
    );
  }

  Widget _preview() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }
    // En portrait, le ratio du capteur est inversé.
    return Center(
      child: AspectRatio(
        aspectRatio: 1 / c.value.aspectRatio,
        child: LayoutBuilder(builder: (context, box) {
          final size = box.biggest;
          return GestureDetector(
            onScaleStart: (_) => _baseZoom = _zoom,
            onScaleUpdate: (d) {
              if (d.pointerCount >= 2) _setZoom(_baseZoom * d.scale);
            },
            onTapUp: (d) => _focusAt(d.localPosition, size),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(c),
                CustomPaint(painter: _LeafFramePainter()),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 12,
                  child: Text(
                    'Placez la feuille dans le cadre',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(blurRadius: 6)]),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: Text(
                    'Fond uni, bonne lumière · pincez pour zoomer',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        shadows: [Shadow(blurRadius: 6)]),
                  ),
                ),
                if (_focusPoint != null)
                  Positioned(
                    left: _focusPoint!.dx - 30,
                    top: _focusPoint!.dy - 30,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amber, width: 2),
                      ),
                    ),
                  ),
                if (_busy)
                  const ColoredBox(
                    color: Colors.black54,
                    child: Center(
                        child: CircularProgressIndicator(color: Colors.white)),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _zoomBar() {
    if (_controller == null || _maxZoom <= _minZoom) {
      return const SizedBox(height: 8);
    }
    final presets =
        [1.0, 2.0, 4.0].where((z) => z >= _minZoom && z <= _maxZoom).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final z in presets)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text('${z.toStringAsFixed(0)}x'),
                    selected: (_zoom - z).abs() < 0.05,
                    onSelected: (_) => _setZoom(z),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.zoom_out, color: Colors.white70),
              Expanded(
                child: Slider(
                  key: const Key('camera-zoom'),
                  value: _zoom,
                  min: _minZoom,
                  max: _maxZoom,
                  label: '${_zoom.toStringAsFixed(1)}x',
                  divisions: ((_maxZoom - _minZoom) * 10).round().clamp(1, 80),
                  onChanged: _setZoom,
                ),
              ),
              SizedBox(
                width: 44,
                child: Text('${_zoom.toStringAsFixed(1)}x',
                    style: const TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton.filledTonal(
            tooltip: 'Importer depuis la galerie',
            iconSize: 28,
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: _busy ? null : _openGallery,
          ),
          GestureDetector(
            key: const Key('camera-shutter'),
            onTap: _capture,
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 5),
              ),
              padding: const EdgeInsets.all(4),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _busy ? Colors.white38 : Colors.white,
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Changer de caméra',
            iconSize: 28,
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: _cameras.length > 1 && !_busy ? _switchCamera : null,
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined,
                color: Colors.white70, size: 56),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Utiliser l’appareil photo du téléphone'),
              onPressed: _systemCamera,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Importer depuis la galerie'),
              onPressed: _openGallery,
            ),
          ],
        ),
      ),
    );
  }
}

/// Assombrit l'extérieur du cadre et dessine ses coins.
/// La taille du cadre correspond au recadrage fait par PhotoService.
class _LeafFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final side = PhotoService.frameRatio * size.shortestSide;
    final rect = Rect.fromCenter(
        center: size.center(Offset.zero), width: side, height: side);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));

    final outside = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(outside, Paint()..color = Colors.black45);

    canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white54);

    // Coins verts plus épais.
    final corner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF7BC86C);
    const l = 34.0;
    final r = rect;
    for (final (p, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawLine(
          p + Offset(0, dy * 24), p + Offset(0, dy * (24 + l)), corner);
      canvas.drawLine(
          p + Offset(dx * 24, 0), p + Offset(dx * (24 + l), 0), corner);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
