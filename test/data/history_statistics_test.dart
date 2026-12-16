import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/data/history_statistics.dart';
import 'package:plant_doctor_ai/data/leaf_catalog.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/models/plant_observation.dart';

void main() {
  final now = DateTime(2026, 12, 7, 12);
  PlantObservation obs(String img, LeafCategory c, int daysAgo,
          {AnalysisMode mode = AnalysisMode.simulation, String notes = ''}) =>
      PlantObservation(
          id: '$img$daysAgo$mode',
          imageId: img,
          category: c,
          date: now.subtract(Duration(days: daysAgo)),
          mode: mode,
          score: 0.9,
          notes: notes);

  test('statistiques : catégories, modes, 7 jours, accord du modèle', () {
    final s = computeStats([
      obs('leaf_03', LeafCategory.taches, 0),
      obs('leaf_06', LeafCategory.taches, 1),
      obs('leaf_01', LeafCategory.saine, 2, mode: AnalysisMode.model),
      obs('leaf_02', LeafCategory.saine, 3,
          mode: AnalysisMode.model), // erreur du modèle
      obs('photo', LeafCategory.jaunissement, 30, mode: AnalysisMode.model),
    ], now: now, expectedOf: (id) => findSample(id)?.simulatedCategory);
    expect(s.total, 5);
    expect(s.byCategory[LeafCategory.taches], 2);
    expect(s.byMode[AnalysisMode.model], 3);
    expect(s.mostFrequent, isIn([LeafCategory.taches, LeafCategory.saine]));
    expect(s.last7Days.map((d) => d.count).toList(), [0, 0, 0, 1, 1, 1, 1]);
    expect(s.modelChecked, 2); // la photo perso n'a pas de catégorie locale
    expect(s.modelAgreements, 1);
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
    expect(lines.first, 'date;image;categorie;mode;score;notes');
    expect(lines[1],
        '2026-12-07 12:00;leaf_01;Feuille saine;simulation (score fictif);90;"dit ""ok"" fin"');
  });
}
