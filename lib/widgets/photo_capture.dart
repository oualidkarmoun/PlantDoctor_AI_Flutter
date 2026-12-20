import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../screens/analysis_screen.dart';
import '../screens/camera_screen.dart';
import '../services/photo_service.dart';

/// Bouton caméra : prendre une photo de la feuille, puis l'analyser.
/// L'écran d'analyse propose « Reprendre la photo » avant de lancer.
Future<void> captureAndAnalysePhoto(BuildContext context) {
  final navigator = Navigator.of(context);
  return _analyse(
    context,
    () => navigator
        .push<String>(MaterialPageRoute(builder: (_) => const CameraScreen())),
    'Reprendre la photo',
  );
}

/// Onglet Galerie : choisir une photo dans la galerie du téléphone,
/// puis l'analyser (« Choisir une autre photo » avant de lancer).
Future<void> pickAndAnalysePhoto(BuildContext context) =>
    _analyse(context, PhotoService.pickFromGallery, 'Choisir une autre photo');

Future<void> _analyse(BuildContext context, Future<String?> Function() getPhoto,
    String retakeLabel) async {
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
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AnalysisScreen(
                photoPath: path,
                retakePhoto: getPhoto,
                retakeLabel: retakeLabel)));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible d'ouvrir l'image : $e")));
  }
}
