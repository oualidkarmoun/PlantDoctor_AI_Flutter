import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/observation_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

AnalysisResult res(LeafCategory c) => AnalysisResult(category: c, score: 0.9);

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
    await store.add(
        imageId: 'leaf_03',
        result: res(LeafCategory.taches),
        notes: '  plant n°2 ');
    expect(store.observations, hasLength(1));
    expect(store.observations.first.category, LeafCategory.taches);
    expect(store.observations.first.notes, 'plant n°2');

    final reloaded = await newStore(); // redémarrage de l'app
    expect(reloaded.observations, hasLength(1));
    expect(reloaded.observations.first.imageId, 'leaf_03');
  });

  test('modification des notes et suppression / annulation', () async {
    final store = await newStore();
    final obs =
        await store.add(imageId: 'photo', result: res(LeafCategory.saine));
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
        result: res(LeafCategory.saine),
        date: now,
        notes: 'serre');
    await store.add(
        imageId: 'leaf_03',
        result: res(LeafCategory.taches),
        date: now.subtract(const Duration(days: 3)));
    await store.add(
        imageId: 'leaf_02',
        result: res(LeafCategory.jaunissement),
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
