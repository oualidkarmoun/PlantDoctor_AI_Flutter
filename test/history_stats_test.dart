import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/data/history_stats.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/models/plant_observation.dart';

void main() {
  final now = DateTime(2026, 12, 7, 12);
  PlantObservation obs(String img, LeafCategory c, int daysAgo,
          {String notes = ''}) =>
      PlantObservation(
          id: '$img$daysAgo',
          imageId: img,
          category: c,
          date: now.subtract(Duration(days: daysAgo)),
          score: 0.9,
          notes: notes);

  test('statistiques : catégories et 7 derniers jours', () {
    final s = computeStats([
      obs('a', LeafCategory.taches, 0),
      obs('b', LeafCategory.taches, 1),
      obs('c', LeafCategory.saine, 2),
      obs('d', LeafCategory.saine, 3),
      obs('e', LeafCategory.jaunissement, 30),
    ], now: now);
    expect(s.total, 5);
    expect(s.byCategory[LeafCategory.taches], 2);
    expect(s.mostFrequent, isIn([LeafCategory.taches, LeafCategory.saine]));
    expect(s.last7Days.map((d) => d.count).toList(), [0, 0, 0, 1, 1, 1, 1]);
  });

  test('statistiques vides', () {
    final s = computeStats([], now: now);
    expect(s.total, 0);
    expect(s.mostFrequent, isNull);
    expect(s.share(LeafCategory.saine), 0);
  });

  test('CSV : en-tête, échappement des guillemets', () {
    final csv = observationsToCsv(
        [obs('leaf_01', LeafCategory.saine, 0, notes: 'dit "ok"\nfin')]);
    final lines = csv.trim().split('\n');
    expect(lines.first, 'date;image;categorie;score;notes');
    expect(
        lines[1], '2026-12-07 12:00;leaf_01;Feuille saine;90;"dit ""ok"" fin"');
  });
}
