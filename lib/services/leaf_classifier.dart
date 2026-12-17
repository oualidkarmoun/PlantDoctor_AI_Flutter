import 'dart:typed_data';

import '../models/analysis_result.dart';
import '../models/leaf_category.dart';

/// Nom, dans labels.txt, de la catégorie de rejet « ce n'est pas une feuille ».
const notLeafLabel = 'autre';

/// Résultat brut d'un classifieur : probabilités par catégorie.
class ClassifierOutput {
  final Map<LeafCategory, double> probabilities;
  final Duration inferenceTime;

  /// Probabilité « ce n'est pas une feuille » (label `autre` du modèle).
  /// null si le modèle n'a pas cette sortie.
  final double? notLeafProbability;

  const ClassifierOutput(this.probabilities, this.inferenceTime,
      {this.notLeafProbability});

  /// Vrai si « autre » est plus probable que chacune des catégories de feuille.
  bool get isNotLeaf {
    final p = notLeafProbability;
    if (p == null) return false;
    return probabilities.values.every((v) => p > v);
  }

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
AnalysisResult resultFromModel(ClassifierOutput out) {
  final best = out.best;
  return AnalysisResult(
    category: best,
    score: out.probabilities[best] ?? 0,
    probabilities: out.probabilities,
    inferenceTime: out.inferenceTime,
  );
}
