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
}
