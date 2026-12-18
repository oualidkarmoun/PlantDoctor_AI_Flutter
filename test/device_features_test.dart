import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/models/plant_observation.dart';
import 'package:plant_doctor_ai/services/app_preferences.dart';
import 'package:plant_doctor_ai/services/home_widget_service.dart';
import 'package:plant_doctor_ai/services/reminder_service.dart';
import 'package:plant_doctor_ai/services/share_service.dart';
import 'package:plant_doctor_ai/services/observation_store.dart';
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

    test('le texte suit la fréquence choisie dans les réglages', () {
      expect(ReminderService.reminderBody(LeafCategory.taches, null),
          startsWith('Il y a 3 jours'));
      expect(ReminderService.reminderBody(LeafCategory.taches, null, days: 7),
          startsWith('Il y a 7 jours'));
      expect(ReminderService.reminderBody(LeafCategory.taches, null, days: 1),
          startsWith('Hier'));
    });
  });

  test('réglages vibrations / rappels : enregistrés et relus', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPreferences.load();
    expect(prefs.vibrationEnabled, isTrue);
    expect(prefs.remindersEnabled, isTrue);
    expect(prefs.reminderDays, 3);
    await prefs.setVibrationEnabled(false);
    await prefs.setRemindersEnabled(false);
    await prefs.setReminderDays(7);
    final reloaded = await AppPreferences.load(); // redémarrage de l'app
    expect(reloaded.vibrationEnabled, isFalse);
    expect(reloaded.remindersEnabled, isFalse);
    expect(reloaded.reminderDays, 7);
  });

  test('texte de partage : catégorie et score', () {
    const r = AnalysisResult(category: LeafCategory.taches, score: 0.87);
    final text = ShareService.shareText(r, leafName: 'Image 03 · Tomate');
    expect(text, contains('Taches visibles'));
    expect(text, contains('Confiance : 87 %'));
    expect(text, contains('Image 03 · Tomate'));
  });

  test('widget : données de la dernière analyse', () {
    final obs = PlantObservation(
      id: '1',
      imageId: 'leaf_02',
      category: LeafCategory.jaunissement,
      date: DateTime(2026, 12, 16),
      score: 0.92,
    );
    final data = HomeWidgetService.widgetData(obs);
    expect(data['widget_title'], 'Jaunissement');
    expect(data['widget_details'], 'Confiance : 92 % · 16/12/2026');
    expect(data['widget_color'], '#C79100');
    expect(
        HomeWidgetService.widgetData(null)['widget_title'], 'Aucune analyse');
  });

  test('le widget est prévenu à chaque ajout / suppression', () async {
    SharedPreferences.setMockInitialValues({});
    final seen = <PlantObservation?>[];
    final store = ObservationStore(onLatestChanged: seen.add);
    await store.load();
    const r = AnalysisResult(category: LeafCategory.taches, score: 0.8);
    final a = await store.add(
        imageId: 'leaf_03', result: r, date: DateTime(2026, 12, 1));
    final b = await store.add(
        imageId: 'leaf_06', result: r, date: DateTime(2026, 12, 2));
    await store.updateNotes(a.id, 'note'); // pas de mise à jour du widget
    await store.remove(b.id);
    expect(seen.map((o) => o?.id), [null, a.id, b.id, a.id]);
  });
}
