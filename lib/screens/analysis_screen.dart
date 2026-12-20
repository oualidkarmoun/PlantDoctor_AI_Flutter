import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../services/app_preferences.dart';
import '../services/leaf_classifier.dart';
import '../services/leaf_detector.dart';
import '../services/reminder_service.dart';
import '../services/vibration_service.dart';
import '../widgets/analysis_widgets.dart';
import '../widgets/leaf_image.dart';
import '../widgets/pd_ui.dart';
import 'sheet_screen.dart';

/// Écran 3 — Analyse : préparation, « Analyse en cours… » puis résultat
/// du modèle IA embarqué.
class AnalysisScreen extends StatefulWidget {
  final String? photoPath;

  /// Durée minimale de l'écran « Analyse en cours » : le modèle répond en
  /// quelques millisecondes, on laisse le temps de voir les étapes.
  final Duration minLoadingTime;

  /// Reprend une photo (caméra) ou en choisit une autre (galerie) avant
  /// l'analyse. Renvoie le nouveau chemin, ou null si annulé.
  /// Sans elle, le bouton « Reprendre » n'est pas affiché.
  final Future<String?> Function()? retakePhoto;

  /// Texte du bouton : « Reprendre la photo » ou « Choisir une autre photo ».
  final String retakeLabel;

  const AnalysisScreen({
    super.key,
    this.photoPath,
    this.minLoadingTime = const Duration(milliseconds: 2400),
    this.retakePhoto,
    this.retakeLabel = 'Reprendre la photo',
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool _loading = false;
  AnalysisResult? _result;
  String? _error;

  /// Photo refusée : ce n'est pas une feuille (ML Kit ou sortie « autre »).
  _NotLeaf? _notLeaf;

  bool get _hasImage => widget.photoPath != null;

  Future<Uint8List> _imageBytes() =>
      File(widget.photoPath!).readAsBytes(); // jamais appelé sur le web

  /// Photo refusée (ML Kit ou sortie « autre » du modèle) : on laisse
  /// l'écran « Analyse en cours » visible le temps minimal, puis on explique.
  Future<void> _rejectNotLeaf(
      Future<void> Function() waitMin, _NotLeaf reason, bool vibrate) async {
    await waitMin();
    if (!mounted) return;
    if (vibrate) HapticFeedback.heavyImpact();
    setState(() => _notLeaf = reason);
  }

  /// Nouvelle photo : remplace cet écran par celui de la nouvelle photo.
  Future<void> _retake() async {
    final retake = widget.retakePhoto;
    if (retake == null) return;
    HapticFeedback.selectionClick();
    final String? path;
    try {
      path = await retake();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Impossible d'ouvrir l'image : $e")));
      }
      return;
    }
    if (path == null || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AnalysisScreen(
          photoPath: path,
          minLoadingTime: widget.minLoadingTime,
          retakePhoto: widget.retakePhoto,
          retakeLabel: widget.retakeLabel,
        ),
      ),
    );
  }

  Future<void> _run() async {
    if (!_hasImage) return;
    final classifier = context.read<LeafClassifier>();
    // Fourni par PlantDoctorApp (ML Kit sur téléphone, « tout accepter » ailleurs).
    final detector = context.read<LeafDetector>();
    // Réglages : vibrations et rappels (écran Paramètres).
    final prefs = context.read<AppPreferences>();
    final vibrate = prefs.vibrationEnabled;
    HapticFeedback.lightImpact();
    setState(() {
      _loading = true;
      _result = null;
      _error = null;
      _notLeaf = null;
    });
    final watch = Stopwatch()..start();
    Future<void> waitMin() async {
      final rest = widget.minLoadingTime - watch.elapsed;
      if (rest > Duration.zero) await Future.delayed(rest);
    }

    try {
      // Étape 1 : Google ML Kit — la photo montre-t-elle une plante ?
      // Il renvoie aussi la photo recadrée sur la feuille, si utile.
      final check = await detector.check(widget.photoPath!);
      if (!check.isLeaf) {
        await _rejectNotLeaf(waitMin, _NotLeaf(labels: check.labels), vibrate);
        return;
      }
      final focusPath = check.focusPath;

      // Étape 2 : le modèle — saine / taches / jaunissement (+ « autre »).
      await classifier.load();
      final out = await classifier.classify(focusPath != null
          ? await File(focusPath).readAsBytes()
          : await _imageBytes());
      if (out.isNotLeaf) {
        await _rejectNotLeaf(waitMin, const _NotLeaf(), vibrate);
        return;
      }
      await waitMin();
      final result = resultFromModel(out);
      if (!mounted) return;
      setState(() => _result = result);
      // Courte vibration à l'affichage du résultat (si activée).
      if (vibrate) unawaited(VibrationService.resultShown());
      // Taches / jaunissement : rappel pour revérifier (si activé).
      if (prefs.remindersEnabled) {
        unawaited(ReminderService.scheduleIfNeeded(
          result: result,
          imageKey: widget.photoPath!,
          after: Duration(days: prefs.reminderDays),
        ));
      }
    } catch (e) {
      if (!mounted) return;
      if (vibrate) HapticFeedback.heavyImpact();
      setState(() => _error = e is StateError ? e.message : '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasImage) {
      return const Scaffold(
        appBar: PdTopBar(title: 'Analyse', back: true),
        body: Center(
          key: Key('no-selection'),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
                "Aucune image sélectionnée.\nPrenez une photo ou choisissez-en une dans la galerie.",
                textAlign: TextAlign.center),
          ),
        ),
      );
    }
    final result = _result;

    if (_loading) {
      return Scaffold(
        appBar: const PdTopBar(title: 'Analyse en cours', back: true),
        body: _LoadingView(
          key: const Key('loading'),
          photoPath: widget.photoPath,
          duration: widget.minLoadingTime,
        ),
      );
    }

    return Scaffold(
      appBar: PdTopBar(
          title: result == null ? 'Nouvelle analyse' : 'Résultat', back: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          _PhotoHeader(photoPath: widget.photoPath, done: result != null),
          const SizedBox(height: 12),
          if (result == null && _notLeaf != null)
            _NotLeafCard(reason: _notLeaf!)
          else if (result == null) ...[
            const _ReadyCard(),
            if (_error != null) ...[
              const SizedBox(height: 11),
              PdCard(
                key: const Key('analysis-error'),
                color: Theme.of(context).colorScheme.errorContainer,
                shadow: false,
                child: Row(children: [
                  Icon(Icons.error_outline,
                      color: Theme.of(context).colorScheme.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer))),
                ]),
              ),
            ],
          ] else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _ResultView(
                  key: ValueKey(result), result: result, onRerun: _run),
            ),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        child: result == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const Key('run-analysis'),
                    onPressed: _notLeaf == null
                        ? _run
                        : widget.retakePhoto != null
                            ? _retake
                            : () => Navigator.maybePop(context),
                    icon: Icon(
                        _notLeaf != null
                            ? Icons.photo_camera_outlined
                            : Icons.auto_awesome_rounded,
                        size: 20),
                    label: Text(_notLeaf != null
                        ? (widget.retakePhoto != null
                            ? widget.retakeLabel
                            : 'Choisir une autre photo')
                        : "Lancer l'analyse"),
                  ),
                  // Photo refusée : le bouton principal propose déjà d'en changer.
                  if (widget.retakePhoto != null && _notLeaf == null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('retake-photo'),
                      onPressed: _retake,
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      label: Text(widget.retakeLabel),
                    ),
                  ],
                ],
              )
            : FilledButton.icon(
                key: const Key('open-sheet'),
                icon: const Icon(Icons.description_outlined, size: 19),
                label: const Text('Lire la fiche d’observation'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SheetScreen(
                          result: result, photoPath: widget.photoPath)),
                ),
              ),
      ),
    );
  }
}

/// Photo analysée (260 px, coins 24) avec l'étiquette « Modèle IA ».
class _PhotoHeader extends StatelessWidget {
  final String? photoPath;
  final bool done;
  const _PhotoHeader({this.photoPath, this.done = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 260,
      child: Stack(fit: StackFit.expand, children: [
        Hero(
          tag: 'leaf-$photoPath',
          child: LeafImage(
              filePath: photoPath, borderRadius: BorderRadius.circular(24)),
        ),
        Positioned(
          left: 12,
          top: 12,
          child: PdTag(
            text: 'MODÈLE IA',
            icon: Icons.memory_rounded,
            background: scheme.primaryContainer,
            foreground: scheme.onPrimaryContainer,
          ),
        ),
        if (done)
          Positioned(
            right: 12,
            top: 12,
            child: PdTag(
              text: 'ANALYSÉE',
              icon: Icons.check_circle_rounded,
              background: scheme.primary,
              foreground: scheme.onPrimary,
            ),
          ),
      ]),
    );
  }
}

/// Carte avant l'analyse : ce que le modèle va faire.
class _ReadyCard extends StatelessWidget {
  const _ReadyCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget step(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Row(children: [
            PdIconBox(icon: icon, size: 30, radius: 10),
            const SizedBox(width: 10),
            Expanded(
                child: Text(text,
                    style: TextStyle(
                        fontSize: 12.5, color: scheme.onSurfaceVariant))),
          ]),
        );
    return PdCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('PHOTO DE LA FEUILLE',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: scheme.onSurfaceVariant)),
          const SizedBox(height: 6),
          Text('Prête pour l’analyse',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Le modèle IA va examiner la feuille en trois étapes :',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant)),
          step(
              Icons.crop_rounded, 'Préparation et mise à l’échelle de l’image'),
          step(Icons.palette_outlined,
              'Lecture des couleurs, des formes et des contrastes'),
          step(Icons.insights_rounded,
              'Calcul de la probabilité de chaque catégorie'),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in LeafCategory.values) CategoryPill(category: c),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Icon(Icons.wifi_off_rounded,
                size: 15, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Analyse faite sur le téléphone, sans Internet.',
                  style: TextStyle(
                      fontSize: 11.5, color: scheme.onSurfaceVariant)),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Étapes affichées pendant l'analyse.
const _steps = [
  (
    Icons.crop_rounded,
    'Préparation de l’image',
    'Recadrage et mise à l’échelle'
  ),
  (
    Icons.palette_outlined,
    'Lecture des indices visuels',
    'Couleurs, formes et contrastes'
  ),
  (
    Icons.insights_rounded,
    'Calcul des probabilités',
    'Comparaison des trois catégories'
  ),
];

/// « Analyse en cours… » : photo balayée, pourcentage, étapes.
class _LoadingView extends StatefulWidget {
  final String? photoPath;
  final Duration duration;
  const _LoadingView(
      {super.key, this.photoPath, this.duration = const Duration(seconds: 2)});

  @override
  State<_LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<_LoadingView>
    with TickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat(reverse: true);

  /// Avancement affiché : 0 → 96 % sur la durée minimale (100 % au résultat).
  late final AnimationController _progress = AnimationController(
      vsync: this,
      duration: widget.duration > Duration.zero
          ? widget.duration
          : const Duration(milliseconds: 1))
    ..animateTo(0.96, curve: Curves.easeInOutCubic);

  @override
  void dispose() {
    _scan.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        // Photo avec cadre de visée et ligne de balayage
        AspectRatio(
          aspectRatio: 1.15,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(fit: StackFit.expand, children: [
              LeafImage(
                  filePath: widget.photoPath, borderRadius: BorderRadius.zero),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x33000000),
                      Color(0x00000000),
                      Color(0x66000000)
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(18),
                child: CustomPaint(painter: _CornersPainter()),
              ),
              AnimatedBuilder(
                animation: _scan,
                builder: (_, __) => Align(
                  alignment: Alignment(0, -0.85 + 1.7 * _scan.value),
                  child: Container(
                    height: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00D7F6A3),
                          Color(0x55D7F6A3),
                          Color(0xFFD7F6A3),
                          Color(0x00D7F6A3),
                        ],
                        stops: [0, 0.7, 0.75, 1],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                bottom: 14,
                child: PdTag(
                  text: 'VISION PAR ORDINATEUR',
                  icon: Icons.center_focus_strong_rounded,
                  background: const Color(0xCC0F1A12),
                  foreground: const Color(0xFFD7F6A3),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        PdCard(
          padding: const EdgeInsets.all(16),
          child: AnimatedBuilder(
            animation: _progress,
            builder: (context, _) {
              final p = _progress.value;
              final current =
                  (p * _steps.length).floor().clamp(0, _steps.length - 1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Analyse en cours…',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                  fontSize: 22, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text('Étape ${current + 1} sur ${_steps.length}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    Text('${(p * 100).round()} %',
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary)),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                        value: p,
                        minHeight: 8,
                        color: scheme.primary,
                        backgroundColor: scheme.surfaceContainerHighest),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < _steps.length; i++)
                    _StepRow(
                      icon: _steps[i].$1,
                      title: _steps[i].$2,
                      subtitle: _steps[i].$3,
                      state: i < current
                          ? _StepState.done
                          : i == current
                              ? _StepState.active
                              : _StepState.pending,
                      last: i == _steps.length - 1,
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        const PdNotice(
          icon: Icons.lock_outline_rounded,
          text:
              'La photo reste sur votre téléphone : l’analyse se fait hors ligne.',
        ),
      ],
    );
  }
}

enum _StepState { done, active, pending }

class _StepRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final _StepState state;
  final bool last;
  const _StepRow(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.state,
      this.last = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = state == _StepState.active;
    final done = state == _StepState.done;
    final Widget badge = done
        ? Container(
            width: 30,
            height: 30,
            decoration:
                BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 18, color: scheme.onPrimary),
          )
        : active
            ? SizedBox(
                width: 30,
                height: 30,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                      strokeWidth: 2.5, color: scheme.primary),
                  Icon(icon, size: 15, color: scheme.primary),
                ]),
              )
            : Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle),
                child: Icon(icon, size: 15, color: scheme.onSurfaceVariant),
              );
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: state == _StepState.pending ? 0.55 : 1,
        child: Row(children: [
          badge,
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: scheme.onSurface)),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 11.5, color: scheme.onSurfaceVariant)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Coins du cadre de visée.
class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size s) {
    const l = 26.0;
    final p = Paint()
      ..color = const Color(0xFFD7F6A3)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final w = s.width, h = s.height;
    canvas
      ..drawPath(
          Path()
            ..moveTo(0, l)
            ..lineTo(0, 0)
            ..lineTo(l, 0),
          p)
      ..drawPath(
          Path()
            ..moveTo(w - l, 0)
            ..lineTo(w, 0)
            ..lineTo(w, l),
          p)
      ..drawPath(
          Path()
            ..moveTo(0, h - l)
            ..lineTo(0, h)
            ..lineTo(l, h),
          p)
      ..drawPath(
          Path()
            ..moveTo(w - l, h)
            ..lineTo(w, h)
            ..lineTo(w, h - l),
          p);
  }

  @override
  bool shouldRepaint(_CornersPainter old) => false;
}

/// Résultat : en-tête, répartition des symptômes (feuille malade), relance.
class _ResultView extends StatelessWidget {
  final AnalysisResult result;
  final VoidCallback onRerun;
  const _ResultView({super.key, required this.result, required this.onRerun});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultHeaderCard(key: const Key('result-card'), result: result),
        if (ProbabilityCard.showsSymptomCard(result)) ...[
          const SizedBox(height: 11),
          ProbabilityCard(result: result),
        ],
        const SizedBox(height: 4),
        Align(
          child: TextButton.icon(
            key: const Key('rerun-analysis'),
            onPressed: onRerun,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Relancer l’analyse'),
          ),
        ),
      ],
    );
  }
}

/// Pourquoi la photo a été refusée.
class _NotLeaf {
  /// Ce que ML Kit voit dans la photo (ex. Cat 92 %). Vide quand c'est le
  /// modèle (sortie « autre ») qui refuse la photo.
  final List<DetectedLabel> labels;

  const _NotLeaf({this.labels = const []});
}

/// Affiché quand la photo ne semble pas contenir de feuille.
class _NotLeafCard extends StatelessWidget {
  final _NotLeaf reason;
  const _NotLeafCard({required this.reason});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PdCard(
      key: const Key('not-leaf'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            PdIconBox(
                icon: Icons.image_not_supported_outlined, size: 40, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Ce n’est pas une feuille',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 10),
          Text('Aucune photo de feuille n’a été détectée.',
              style: TextStyle(fontSize: 13.5, color: scheme.onSurface)),
          const SizedBox(height: 6),
          Text(
              'Prenez une seule feuille en photo, de près, bien éclairée, '
              'sur un fond uni.',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
          if (reason.labels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('ON VOIT PLUTÔT',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: scheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (i, l) in reason.labels.take(3).indexed)
                PdTag(
                  // Clé unique par étiquette (deux voisins ne peuvent pas
                  // avoir la même clé).
                  key: ValueKey('not-leaf-label-$i'),
                  text: l.label,
                  background: scheme.surfaceContainerHighest,
                  foreground: scheme.onSurfaceVariant,
                ),
            ]),
          ],
        ],
      ),
    );
  }
}
