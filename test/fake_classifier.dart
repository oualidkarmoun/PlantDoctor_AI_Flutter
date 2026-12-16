import 'dart:typed_data';

import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/ia/leaf_classifier.dart';

/// Faux classifieur pour les tests (pas de bibliothèque native TFLite).
class FakeClassifier implements LeafClassifier {
  final Map<LeafCategory, double> probs;
  bool loaded = false;
  int calls = 0;
  FakeClassifier(
      [this.probs = const {
        LeafCategory.saine: 0.05,
        LeafCategory.taches: 0.9,
        LeafCategory.jaunissement: 0.05,
      }]);

  @override
  bool get isReady => loaded;

  @override
  Future<void> load() async => loaded = true;

  @override
  Future<ClassifierOutput> classify(Uint8List imageBytes) async {
    calls++;
    return ClassifierOutput(probs, const Duration(milliseconds: 12));
  }

  @override
  void dispose() {}
}
