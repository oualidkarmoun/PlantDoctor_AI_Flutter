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

  const PlantObservation({
    required this.id,
    required this.imageId,
    required this.category,
    required this.date,
    this.notes = '',
    this.score = 0,
    this.imagePath,
  });

  PlantObservation copyWith({String? notes}) => PlantObservation(
        id: id,
        imageId: imageId,
        imagePath: imagePath,
        category: category,
        date: date,
        notes: notes ?? this.notes,
        score: score,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'imageId': imageId,
        'imagePath': imagePath,
        'category': category.name,
        'date': date.toIso8601String(),
        'notes': notes,
        'score': score,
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
    return PlantObservation(
      id: id,
      imageId: imageId,
      imagePath: json['imagePath'] as String?,
      category: category,
      date: date,
      notes: (json['notes'] as String?) ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0,
    );
  }
}
