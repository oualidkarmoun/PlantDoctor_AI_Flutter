import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/data/leaf_catalog.dart';
import 'package:plant_doctor_ai/data/simulation_rules.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/stockage/observation_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<ObservationStore> newStore() async {
    final s = ObservationStore();
    await s.load();
    return s;
  }

  test('Test 3 : une observation ajoutée est dans l’historique et persiste',
      () async {
    final store = await newStore();
    final sample = findSample('leaf_03')!;
    await store.add(
        imageId: sample.id,
        result: simulateAnalysis(sample),
        notes: '  plant n°2 ');
    expect(store.observations, hasLength(1));
    expect(store.observations.first.category, LeafCategory.taches);
    expect(store.observations.first.notes, 'plant n°2');

    final reloaded = await newStore(); // simulation d’un redémarrage
    expect(reloaded.observations, hasLength(1));
    expect(reloaded.observations.first.imageId, 'leaf_03');
  });

  test('modification des notes et suppression / annulation', () async {
    final store = await newStore();
    final s = findSample('leaf_01')!;
    final obs = await store.add(imageId: s.id, result: simulateAnalysis(s));
    await store.updateNotes(obs.id, 'nouvelle note');
    expect(store.observations.first.notes, 'nouvelle note');
    await store.remove(obs.id);
    expect(store.observations, isEmpty);
    await store.restore(obs);
    expect(store.observations, hasLength(1));
  });

  test('filtre par catégorie, par date et recherche', () async {
    final store = await newStore();
    final now = DateTime(2026, 12, 7, 12);
    await store.add(
        imageId: 'leaf_01',
        result: simulateAnalysis(findSample('leaf_01')!),
        date: now,
        notes: 'serre');
    await store.add(
        imageId: 'leaf_03',
        result: simulateAnalysis(findSample('leaf_03')!),
        date: now.subtract(const Duration(days: 3)));
    await store.add(
        imageId: 'leaf_02',
        result: simulateAnalysis(findSample('leaf_02')!),
        date: now.subtract(const Duration(days: 30)));

    expect(store.filter(now: now), hasLength(3));
    expect(store.filter(categories: {LeafCategory.taches}, now: now),
        hasLength(1));
    expect(
        store.filter(
            categories: {LeafCategory.taches, LeafCategory.saine}, now: now),
        hasLength(2));
    expect(store.filter(dateFilter: DateFilter.today, now: now), hasLength(1));
    expect(
        store.filter(dateFilter: DateFilter.last7Days, now: now), hasLength(2));
    expect(
        store.filter(
            dateFilter: DateFilter.day, day: DateTime(2026, 11, 7), now: now),
        hasLength(1));
    expect(store.filter(query: 'SERRE', now: now), hasLength(1));
    // tri : plus récent d’abord
    expect(store.observations.first.imageId, 'leaf_01');
  });

  test('valeurs absentes / JSON corrompu : pas de plantage', () async {
    SharedPreferences.setMockInitialValues({
      ObservationStore.storageKey:
          '[{"id":"1","imageId":"leaf_01","category":"saine","date":"2026-12-01T10:00:00.000"},'
              '{"id":"2","imageId":"leaf_02"},'
              '{"id":"3","imageId":"leaf_03","category":"inconnue","date":"x"},"texte"]',
    });
    final store = await newStore();
    expect(store.observations, hasLength(1));
    expect(store.observations.first.notes, '');
    expect(store.skippedOnLoad, 3);

    SharedPreferences.setMockInitialValues(
        {ObservationStore.storageKey: '{pas du json'});
    final store2 = await newStore();
    expect(store2.observations, isEmpty);
  });
}
