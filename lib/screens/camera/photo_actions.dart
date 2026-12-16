import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/analysis_result.dart';
import '../../services/ia/analysis_mode_settings.dart';
import '../../services/photo/photo_service.dart';
import '../analyse/analysis_screen.dart';
import 'camera_screen.dart';

/// Actions partagées par l'accueil et la galerie :
/// photo réelle -> analyse par le classifieur TFLite.

const _webMessage =
    'La caméra et le modèle IA fonctionnent dans l’application Android / iOS.';

/// Ouvre l'écran caméra (flash, zoom, cadre), puis lance l'analyse.
Future<void> takePhotoAndAnalyse(BuildContext context) async {
  if (kIsWeb) return _snack(context, _webMessage);
  final path = await Navigator.push<String>(
      context, MaterialPageRoute(builder: (_) => const CameraScreen()));
  if (path != null && context.mounted) _analyse(context, path);
}

/// Ouvre la galerie du téléphone, puis lance l'analyse.
Future<void> importPhotoAndAnalyse(BuildContext context) async {
  if (kIsWeb) return _snack(context, _webMessage);
  try {
    final path = await PhotoService.pickFromGallery();
    if (path != null && context.mounted) _analyse(context, path);
  } catch (e) {
    if (context.mounted) _snack(context, "Impossible d'ouvrir l'image : $e");
  }
}

void _analyse(BuildContext context, String path) {
  // La simulation ne connaît que le catalogue : une vraie photo passe
  // forcément par le modèle TFLite.
  context.read<AnalysisSettings>().mode = AnalysisMode.model;
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => AnalysisScreen(photoPath: path)));
}

void _snack(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
