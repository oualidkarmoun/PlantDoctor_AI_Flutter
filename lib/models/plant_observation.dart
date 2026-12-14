/// Observation enregistrée dans l'historique.
///
/// TODO(équipe) : compléter si besoin.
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
    this.notes = '',
  });
}
