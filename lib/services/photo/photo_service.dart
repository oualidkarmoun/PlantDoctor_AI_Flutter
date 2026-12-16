import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Gestion des photos réelles (caméra / galerie du téléphone).
///
/// Les fichiers renvoyés par la caméra ou par image_picker sont dans le
/// dossier CACHE : Android peut les effacer à tout moment. Pour que
/// l'historique garde l'image, on la copie dans le dossier de l'application.
class PhotoService {
  /// Part du plus petit côté de l'image occupée par le cadre de visée
  /// (même valeur que dans CameraScreen).
  static const double frameRatio = 0.8;

  /// Ouvre la galerie du téléphone (Photo Picker Android, aucune permission).
  /// Renvoie le chemin définitif de l'image, ou null si annulé.
  static Future<String?> pickFromGallery() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 1024, imageQuality: 90);
    if (file == null) return null;
    return persist(file.path);
  }

  /// Appareil photo du système (secours si l'écran caméra ne marche pas).
  static Future<String?> takeWithSystemCamera() async {
    final file = await ImagePicker().pickImage(
        source: ImageSource.camera, maxWidth: 1024, imageQuality: 90);
    if (file == null) return null;
    return persist(file.path);
  }

  /// Copie l'image dans le dossier `documents/photos/` et renvoie le nouveau chemin.
  static Future<String> persist(String tempPath) async {
    final dir = await _photosDir();
    final ext = tempPath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final target =
        '${dir.path}/photo_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(tempPath).copy(target);
    return target;
  }

  /// Photo prise avec notre écran caméra : on garde seulement la zone du
  /// cadre (la feuille), redimensionnée à 1024 px max, puis on l'enregistre.
  static Future<String> persistCroppedToFrame(String tempPath) async {
    final bytes = await File(tempPath).readAsBytes();
    // Décodage / recadrage dans un isolate pour ne pas figer l'interface.
    final jpg = await compute(cropToFrameJpg, bytes);
    final dir = await _photosDir();
    final target =
        '${dir.path}/photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(target).writeAsBytes(jpg, flush: true);
    return target;
  }

  static Future<Directory> _photosDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/photos');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}

/// Recadre le carré central (taille = frameRatio × petit côté).
/// Fonction de premier niveau : obligatoire pour compute().
Uint8List cropToFrameJpg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Photo illisible');
  // Applique la rotation EXIF (photo prise en portrait).
  final upright = img.bakeOrientation(decoded);
  final side = (PhotoService.frameRatio *
          (upright.width < upright.height ? upright.width : upright.height))
      .round();
  final x = (upright.width - side) ~/ 2;
  final y = (upright.height - side) ~/ 2;
  var cropped = img.copyCrop(upright, x: x, y: y, width: side, height: side);
  if (side > 1024) {
    cropped = img.copyResize(cropped,
        width: 1024, height: 1024, interpolation: img.Interpolation.linear);
  }
  return img.encodeJpg(cropped, quality: 90);
}
