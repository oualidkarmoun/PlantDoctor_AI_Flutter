import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../screens/analysis_screen.dart';
import '../screens/camera_screen.dart';
import '../services/analysis_settings.dart';
import '../services/photo_service.dart';

/// Photo personnelle -> analyse avec le modèle IA embarqué.
/// Utilisé par la carte « Analyser ma photo » (galerie) et par le bouton
/// caméra central de la barre de navigation.
Future<void> captureAndAnalysePhoto(BuildContext context) async {
  if (kIsWeb) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text(
              'Photo personnelle : disponible dans l’application Android / iOS.')));
    return;
  }
  final source = await showModalBottomSheet<_Source>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(
              'Analyser ma photo avec le modèle IA embarqué (fonctionne hors ligne).'),
        ),
        ListTile(
          key: const Key('source-camera'),
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('Prendre une photo'),
          onTap: () => Navigator.pop(ctx, _Source.camera),
        ),
        ListTile(
          key: const Key('source-gallery'),
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choisir dans le téléphone'),
          onTap: () => Navigator.pop(ctx, _Source.gallery),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null || !context.mounted) return;
  final settings = context.read<AnalysisSettings>();
  try {
    // Caméra : notre écran (flash, zoom, mise au point, cadre).
    // Téléphone : sélecteur de photos du système.
    final String? path = source == _Source.camera
        ? await Navigator.push<String>(context,
            MaterialPageRoute(builder: (_) => const CameraScreen()))
        : await PhotoService.pickFromGallery();
    if (path == null || !context.mounted) return;
    settings.mode = AnalysisMode.model; // seule option possible pour une photo
    Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AnalysisScreen(photoPath: path)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible d'ouvrir l'image : $e")));
  }
}

enum _Source { camera, gallery }
