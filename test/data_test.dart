import 'package:flutter_test/flutter_test.dart';
import 'package:plantdoctor_ai/data/leaf_data.dart';
import 'package:plantdoctor_ai/data/observation_store.dart';
import 'package:plantdoctor_ai/models/leaf_category.dart';

void main() {
  test('le jeu d\'essai contient au moins 6 images', () {
    expect(leafCatalog.length, greaterThanOrEqualTo(6));
    expect(leafCatalog.map((l) => l.id).toSet().length, leafCatalog.length);
  });

  test('exemple du sujet : Image 03 -> taches visibles (simulation)', () {
    final leaf = findLeaf('leaf_03')!;
    expect(leaf.displayName, 'Image 03');
    expect(simulateAnalysis(leaf).simulatedLabel,
        'Taches visibles (simulation)');
  });

  test('le score fictif reste entre 0.70 et 0.95', () {
    for (final leaf in leafCatalog) {
      final s = fictiveScore(leaf.id);
      expect(s, inInclusiveRange(0.70, 0.95));
      expect(fictiveScore(leaf.id), s);
    }
  });

  test('ajout, notes, filtre et suppression d\'observations', () {
    final store = ObservationStore();
    final a = store.add(
        imageId: 'leaf_01',
        category: LeafCategory.saine,
        date: DateTime(2026, 12, 1));
    store.add(
        imageId: 'leaf_03',
        category: LeafCategory.taches,
        notes: ' à revoir ',
        date: DateTime(2026, 12, 2));
    expect(store.observations.first.notes, 'à revoir');

    store.updateNotes(a.id, 'feuille du balcon');
    expect(store.filter(category: LeafCategory.saine).single.notes,
        'feuille du balcon');
    expect(store.filter(day: DateTime(2026, 12, 2)).single.imageId, 'leaf_03');

    store.remove(a.id);
    expect(store.observations.length, 1);
  });
}
