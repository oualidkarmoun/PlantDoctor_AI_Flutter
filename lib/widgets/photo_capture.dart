import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../screens/analysis_screen.dart';
import '../services/analysis_settings.dart';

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
  final source = await showModalBottomSheet<ImageSource>(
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
          onTap: () => Navigator.pop(ctx, ImageSource.camera),
        ),
        ListTile(
          key: const Key('source-gallery'),
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choisir dans le téléphone'),
          onTap: () => Navigator.pop(ctx, ImageSource.gallery),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null || !context.mounted) return;
  final settings = context.read<AnalysisSettings>();
  try {
    final file = await ImagePicker()
        .pickImage(source: source, maxWidth: 1024, imageQuality: 90);
    if (file == null || !context.mounted) return;
    settings.mode = AnalysisMode.model; // seule option possible pour une photo
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AnalysisScreen(photoPath: file.path)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible d'ouvrir l'image : $e")));
  }
}
