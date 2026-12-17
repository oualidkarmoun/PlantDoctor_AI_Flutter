import 'leaf_category.dart';

/// Mode d'analyse choisi par l'utilisateur.
enum AnalysisMode { simulation, model }

extension AnalysisModeInfo on AnalysisMode {
  String get label =>
      this == AnalysisMode.simulation ? 'Simulation locale' : 'Modèle TFLite';

  /// Étiquette obligatoire affichée sur chaque résultat.
  String get badge => this == AnalysisMode.simulation
      ? 'simulation locale — résultat illustratif'
      : 'modèle IA expérimental — non validé agronomiquement';
}

/// Résultat d'une analyse (simulée ou par le modèle).
class AnalysisResult {
  final LeafCategory category;

  /// Score entre 0 et 1. En simulation, il est FICTIF.
  final double score;
  final AnalysisMode mode;

  /// Probabilités par catégorie (uniquement avec le modèle réel).
  final Map<LeafCategory, double> probabilities;

  /// Catégorie attendue d'après les données locales (null pour une photo perso).
  final LeafCategory? expectedCategory;

  final Duration? inferenceTime;

  const AnalysisResult({
    required this.category,
    required this.score,
    required this.mode,
    this.probabilities = const {},
    this.expectedCategory,
    this.inferenceTime,
  });

  bool get isSimulation => mode == AnalysisMode.simulation;

  /// En dessous de ce seuil, le modèle est considéré comme incertain.
  static const double lowConfidenceThreshold = 0.6;
  bool get isLowConfidence => !isSimulation && score < lowConfidenceThreshold;

  /// Validation : la prédiction correspond-elle aux données locales ?
  bool? get matchesLocalData =>
      expectedCategory == null ? null : expectedCategory == category;
}
