import 'analysis_result.dart';
import 'leaf_category.dart';

/// Observation enregistrée dans l'historique.
class PlantObservation {
  final String id;

  /// "photo" pour une photo prise ou importée ([imagePath] est renseigné).
  final String imageId;
  final String? imagePath;
  final LeafCategory category;
  final DateTime date;
  final String notes;
  final double score;

  /// Probabilités du modèle par catégorie (vide pour les anciennes
  /// observations, enregistrées avant l'ajout de ce champ).
  final Map<LeafCategory, double> probabilities;

  /// Durée de l'analyse par le modèle, en millisecondes (si connue).
  final int? inferenceMs;

  const PlantObservation({
    required this.id,
    required this.imageId,
    required this.category,
    required this.date,
    this.notes = '',
    this.score = 0,
    this.imagePath,
    this.probabilities = const {},
    this.inferenceMs,
  });

  PlantObservation copyWith({String? notes}) => PlantObservation(
        id: id,
        imageId: imageId,
        imagePath: imagePath,
        category: category,
        date: date,
        notes: notes ?? this.notes,
        score: score,
        probabilities: probabilities,
        inferenceMs: inferenceMs,
      );

  /// Reconstruit le résultat d'analyse (écran de détail, PDF).
  /// Sans probabilités enregistrées, seule la catégorie retenue est connue.
  AnalysisResult toResult() => AnalysisResult(
        category: category,
        score: score,
        probabilities:
            probabilities.isEmpty ? {category: score} : probabilities,
        inferenceTime:
            inferenceMs == null ? null : Duration(milliseconds: inferenceMs!),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'imageId': imageId,
        'imagePath': imagePath,
        'category': category.name,
        'date': date.toIso8601String(),
        'notes': notes,
        'score': score,
        if (probabilities.isNotEmpty)
          'probabilities': {
            for (final e in probabilities.entries) e.key.name: e.value
          },
        if (inferenceMs != null) 'inferenceMs': inferenceMs,
      };

  /// Lecture tolérante : renvoie null si une valeur obligatoire est absente
  /// ou invalide (données corrompues), au lieu de faire planter l'app.
  static PlantObservation? tryFromJson(Map<String, dynamic> json) {
    final category = LeafCategoryInfo.fromName(json['category'] as String?);
    final date = DateTime.tryParse(json['date']?.toString() ?? '');
    final id = json['id']?.toString();
    final imageId = json['imageId']?.toString();
    if (category == null || date == null || id == null || imageId == null) {
      return null;
    }
    final probs = <LeafCategory, double>{};
    final rawProbs = json['probabilities'];
    if (rawProbs is Map) {
      for (final e in rawProbs.entries) {
        final c = LeafCategoryInfo.fromName(e.key?.toString());
        final v = e.value;
        if (c != null && v is num) probs[c] = v.toDouble();
      }
    }
    return PlantObservation(
      id: id,
      imageId: imageId,
      imagePath: json['imagePath'] as String?,
      category: category,
      date: date,
      notes: (json['notes'] as String?) ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0,
      probabilities: probs,
      inferenceMs: (json['inferenceMs'] as num?)?.toInt(),
    );
  }
}
