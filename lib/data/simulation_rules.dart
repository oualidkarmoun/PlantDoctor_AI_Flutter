import '../models/analysis_result.dart';
import '../models/leaf_sample.dart';

/// Règle de la SIMULATION LOCALE :
/// image du catalogue -> catégorie prédéfinie (aucun calcul d'IA).
///
/// Le score affiché est FICTIF : il est dérivé de l'identifiant de l'image
/// (toujours le même pour une image donnée, entre 0.70 et 0.95) afin
/// d'illustrer l'interface d'un vrai classifieur.
AnalysisResult simulateAnalysis(LeafSample sample) {
  return AnalysisResult(
    category: sample.simulatedCategory,
    score: fictiveScore(sample.id),
    mode: AnalysisMode.simulation,
    expectedCategory: sample.simulatedCategory,
  );
}

double fictiveScore(String id) {
  var hash = 0;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return 0.70 + (hash % 26) / 100; // 0.70 .. 0.95
}
