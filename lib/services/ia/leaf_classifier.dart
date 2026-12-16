import 'dart:typed_data';

import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';

/// Résultat brut d'un classifieur : probabilités par catégorie.
class ClassifierOutput {
  final Map<LeafCategory, double> probabilities;
  final Duration inferenceTime;
  const ClassifierOutput(this.probabilities, this.inferenceTime);

  LeafCategory get best =>
      probabilities.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
}

/// Interface d'un classifieur d'images de feuilles.
/// Permet d'injecter un faux classifieur dans les tests.
abstract class LeafClassifier {
  /// Prépare le modèle (chargement du fichier). Lève une exception si absent.
  Future<void> load();

  bool get isReady;

  /// [imageBytes] : image encodée (JPEG/PNG).
  Future<ClassifierOutput> classify(Uint8List imageBytes);

  void dispose();
}

/// Construit un AnalysisResult à partir de la sortie du modèle.
AnalysisResult resultFromModel(ClassifierOutput out, {LeafCategory? expected}) {
  final best = out.best;
  return AnalysisResult(
    category: best,
    score: out.probabilities[best] ?? 0,
    mode: AnalysisMode.model,
    probabilities: out.probabilities,
    expectedCategory: expected,
    inferenceTime: out.inferenceTime,
  );
}
