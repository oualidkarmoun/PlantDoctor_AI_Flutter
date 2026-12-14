class PlantObservation {
  final String id;
  final String imageId;
  final String category;
  final DateTime date;
  final String notes;

  const PlantObservation({
    required this.id,
    required this.imageId,
    required this.category,
    required this.date,
    this.notes='',
  });
  PlantObservation copyWith({String? notes}) => PlantObservation(
        id: id,
        imageId: imageId,
        category: category,
        date: date,
        notes: notes ?? this.notes,
      );
}
