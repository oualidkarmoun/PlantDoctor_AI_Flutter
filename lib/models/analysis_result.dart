import 'leaf_category.dart';

/// Résultat d'une analyse par le modèle IA embarqué.
class AnalysisResult {
  final LeafCategory category;

  /// Confiance du modèle pour la catégorie retenue (0 à 1).
  final double score;

  /// Probabilités par catégorie.
  final Map<LeafCategory, double> probabilities;

  final Duration? inferenceTime;

  const AnalysisResult({
    required this.category,
    required this.score,
    this.probabilities = const {},
    this.inferenceTime,
  });

  /// En dessous de ce seuil, le modèle est considéré comme incertain.
  static const double lowConfidenceThreshold = 0.6;
  bool get isLowConfidence => score < lowConfidenceThreshold;

  /// Une maladie secondaire est signalée à partir de cette part des symptômes.
  static const double secondaryDiseaseThreshold = 0.3;

  bool get isHealthy => category == LeafCategory.saine;

  /// Probabilité que la feuille soit malade : taches + jaunissement.
  double get diseaseProbability =>
      (probabilities[LeafCategory.taches] ?? 0) +
      (probabilities[LeafCategory.jaunissement] ?? 0);

  /// Feuille malade : part de chaque symptôme (taches + jaunissement = 100 %).
  /// Une feuille peut être à la fois jaunie et tachée.
  Map<LeafCategory, double> get diseaseShares {
    final t = probabilities[LeafCategory.taches] ?? 0;
    final j = probabilities[LeafCategory.jaunissement] ?? 0;
    if (t + j <= 0) {
      return {
        LeafCategory.jaunissement: category == LeafCategory.jaunissement ? 1 : 0,
        LeafCategory.taches: category == LeafCategory.taches ? 1 : 0,
      };
    }
    return {LeafCategory.jaunissement: j / (t + j), LeafCategory.taches: t / (t + j)};
  }

  /// L'autre symptôme, s'il est assez présent (ex. jaunissement + taches).
  LeafCategory? get secondaryDisease {
    if (isHealthy || probabilities.isEmpty) return null;
    final other = category == LeafCategory.taches
        ? LeafCategory.jaunissement
        : LeafCategory.taches;
    return (diseaseShares[other] ?? 0) >= secondaryDiseaseThreshold ? other : null;
  }
}
