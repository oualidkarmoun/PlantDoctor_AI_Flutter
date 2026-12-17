import 'dart:typed_data';

import 'leaf_classifier.dart';
import 'leaf_detector.dart';

LeafClassifier createLeafClassifier() => UnavailableClassifier();

/// Web : pas de ML Kit -> on accepte toutes les photos.
LeafDetector createLeafDetector() => const AcceptAllLeafDetector();

/// Utilisé dans la version web : tflite_flutter repose sur dart:ffi,
/// qui n'existe pas dans un navigateur.
class UnavailableClassifier implements LeafClassifier {
  static const message =
      'Le modèle TFLite tourne uniquement sur Android / iOS (version web = '
      'démonstration). Installez l’application sur le téléphone ou '
      'l’émulateur pour tester le vrai modèle.';

  @override
  bool get isReady => false;

  @override
  Future<void> load() async => throw StateError(message);

  @override
  Future<ClassifierOutput> classify(Uint8List imageBytes) async =>
      throw StateError(message);

  @override
  void dispose() {}
}
