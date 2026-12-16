import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/models/plant_observation.dart';
import 'package:plant_doctor_ai/services/appareil/home_widget_service.dart';
import 'package:plant_doctor_ai/services/appareil/reminder_service.dart';
import 'package:plant_doctor_ai/services/appareil/share_service.dart';
import 'package:plant_doctor_ai/services/stockage/observation_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Rappel 3 jours', () {
    test('seulement pour taches et jaunissement', () {
      expect(ReminderService.needsReminder(LeafCategory.taches), isTrue);
      expect(ReminderService.needsReminder(LeafCategory.jaunissement), isTrue);
      expect(ReminderService.needsReminder(LeafCategory.saine), isFalse);
      expect(ReminderService.delay, const Duration(days: 3));
    });

    test('même image -> même identifiant (pas de doublon)', () {
      final a = ReminderService.notificationId('leaf_03');
      expect(ReminderService.notificationId('leaf_03'), a);
      expect(ReminderService.notificationId('leaf_06'), isNot(a));
      expect(a, greaterThanOrEqualTo(0));
    });
  });

  test('texte de partage : catégorie et score', () {
    const r = AnalysisResult(
        category: LeafCategory.taches, score: 0.87, mode: AnalysisMode.model);
    final text = ShareService.shareText(r, leafName: 'Image 03 · Tomate');
    expect(text, contains('Taches visibles'));
    expect(text, contains('Confiance : 87 %'));
    expect(text, contains('Image 03 · Tomate'));

    const sim = AnalysisResult(
        category: LeafCategory.saine,
        score: 0.5,
        mode: AnalysisMode.simulation);
    expect(ShareService.shareText(sim), contains('(simulation)'));
    expect(ShareService.shareText(sim), contains('Score fictif : 50 %'));
  });

  test('widget : données de la dernière analyse', () {
    final obs = PlantObservation(
      id: '1',
      imageId: 'leaf_02',
      category: LeafCategory.jaunissement,
      date: DateTime(2026, 12, 16),
      score: 0.92,
      mode: AnalysisMode.model,
    );
    final data = HomeWidgetService.widgetData(obs);
    expect(data['widget_title'], 'Jaunissement');
    expect(data['widget_details'], 'Confiance : 92 % · 16/12/2026');
    expect(data['widget_color'], '#C79100');
    expect(HomeWidgetService.widgetData(null)['widget_title'],
        'Aucune analyse');
  });

  test('le widget est prévenu à chaque ajout / suppression', () async {
    SharedPreferences.setMockInitialValues({});
    final seen = <PlantObservation?>[];
    final store = ObservationStore(onLatestChanged: seen.add);
    await store.load();
    const r = AnalysisResult(
        category: LeafCategory.taches, score: 0.8, mode: AnalysisMode.model);
    final a = await store.add(
        imageId: 'leaf_03', result: r, date: DateTime(2026, 12, 1));
    final b = await store.add(
        imageId: 'leaf_06', result: r, date: DateTime(2026, 12, 2));
    await store.updateNotes(a.id, 'note'); // pas de mise à jour du widget
    await store.remove(b.id);
    expect(seen.map((o) => o?.id), [null, a.id, b.id, a.id]);
  });
}
