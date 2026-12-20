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
///
/// Décision en deux étapes :
///  1. saine ou malade ? On compare « saine » à « taches + jaunissement ».
///     Ex. saine 45 %, jaunissement 35 %, taches 20 % -> malade (55 %) :
///     la feuille n'est déclarée saine que si elle l'est vraiment.
///  2. si malade : le symptôme le plus probable (taches ou jaunissement).
///     La confiance est alors celle d'être malade (taches + jaunissement).
AnalysisResult resultFromModel(ClassifierOutput out) {
  final p = out.probabilities;
  final saine = p[LeafCategory.saine] ?? 0;
  final taches = p[LeafCategory.taches] ?? 0;
  final jaune = p[LeafCategory.jaunissement] ?? 0;
  final sick = taches + jaune;
  final healthy = saine >= sick;
  return AnalysisResult(
    category: healthy
        ? LeafCategory.saine
        : (jaune > taches ? LeafCategory.jaunissement : LeafCategory.taches),
    score: healthy ? saine : sick,
    probabilities: p,
    inferenceTime: out.inferenceTime,
  );
}
