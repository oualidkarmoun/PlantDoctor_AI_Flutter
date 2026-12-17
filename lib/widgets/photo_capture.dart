import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../screens/analysis_screen.dart';
import '../screens/camera_screen.dart';
import '../services/photo_service.dart';

/// Bouton caméra : prendre une photo de la feuille, puis l'analyser.
Future<void> captureAndAnalysePhoto(BuildContext context) =>
    _analyse(context, () async {
      return Navigator.push<String>(
          context, MaterialPageRoute(builder: (_) => const CameraScreen()));
    });

/// Onglet Galerie : choisir une photo dans la galerie du téléphone,
/// puis l'analyser.
Future<void> pickAndAnalysePhoto(BuildContext context) =>
    _analyse(context, PhotoService.pickFromGallery);

Future<void> _analyse(
    BuildContext context, Future<String?> Function() getPhoto) async {
  if (kIsWeb) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text('Disponible dans l’application Android / iOS.')));
    return;
  }
  try {
    final path = await getPhoto();
    if (path == null || !context.mounted) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => AnalysisScreen(photoPath: path)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible d'ouvrir l'image : $e")));
  }
}
