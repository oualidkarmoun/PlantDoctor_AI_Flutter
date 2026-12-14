import 'leaf_category.dart';

/// Une observation enregistrée dans l'historique.
class PlantObservation {
  final String id;
  final String imageId;
  final LeafCategory category;
  final DateTime date;
  final String notes;

  const PlantObservation({
    required this.id,
    required this.imageId,
    required this.category,
    required this.date,
    this.notes = '',
  });

  /// Copie de l'observation avec de nouvelles notes.
  PlantObservation copyWith({String? notes}) => PlantObservation(
        id: id,
        imageId: imageId,
        category: category,
        date: date,
        notes: notes ?? this.notes,
      );
}
