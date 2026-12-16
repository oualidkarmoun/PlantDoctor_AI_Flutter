import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/main.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/screens/analyse/analysis_screen.dart';
import 'package:plant_doctor_ai/screens/analyse/observation_sheet_screen.dart';
import 'package:plant_doctor_ai/services/ia/analysis_mode_settings.dart';
import 'package:plant_doctor_ai/services/stockage/app_preferences.dart';
import 'package:plant_doctor_ai/services/stockage/observation_store.dart';
import 'package:plant_doctor_ai/widgets/feuille/leaf_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_classifier.dart';

Future<ObservationStore> pumpApp(WidgetTester tester,
    {AnalysisSettings? settings,
    FakeClassifier? classifier,
    bool onboardingDone = true}) async {
  // Taille d'un téléphone (360 x 800 dp)
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = ObservationStore();
  await tester.runAsync(store.load);
  await tester.pumpWidget(PlantDoctorApp(
      store: store,
      classifier: classifier ?? FakeClassifier(),
      settings: settings,
      preferences: AppPreferences(onboardingDone: onboardingDone),
      showSplash: false,
      showGuide: !onboardingDone));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    simulationDelay = const Duration(milliseconds: 300);
  });

  testWidgets('Test 1 : aucun résultat avant la sélection d’une image',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('start-observation')));
    await tester.pumpAndSettle();

    final button = tester
        .widget<ButtonStyleButton>(find.byKey(const Key('analyse-button')));
    expect(button.onPressed, isNull, reason: 'bouton désactivé sans sélection');
    expect(find.byKey(const Key('result-card')), findsNothing);

    // Écran d’analyse ouvert sans image : message, pas de résultat.
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => const AnalysisScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-selection')), findsOneWidget);
    expect(find.byKey(const Key('run-analysis')), findsNothing);
    expect(find.byKey(const Key('result-card')), findsNothing);
  });

  testWidgets('Tests 2-3-4 : galerie -> analyse -> fiche -> historique',
      (tester) async {
    final store = await pumpApp(tester);

    await tester.tap(find.byKey(const Key('start-observation')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tile-leaf_03')));
    await tester.pump();
    expect(find.text('Image 03 sélectionnée (Tomate).'), findsOneWidget);
    await tester.tap(find.byKey(const Key('analyse-button')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('run-analysis')));
    await tester.tap(find.byKey(const Key('run-analysis')));
    await tester.pump();
    expect(find.byKey(const Key('loading')),
        findsOneWidget); // indicateur de chargement
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Test 2 : catégorie = données locales ; Test 4 : mention "simulation"
    expect(find.text('Taches visibles (simulation)'), findsOneWidget);
    expect(find.textContaining('simulation locale'), findsWidgets);
    expect(find.text('Score fictif (simulation)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('open-sheet')));
    await tester.tap(find.byKey(const Key('open-sheet')));
    await tester.pumpAndSettle();
    expect(find.text("Fiche d'observation"), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const Key('save-observation')), 300,
        scrollable: find
            .descendant(
                of: find.byType(SheetScreen), matching: find.byType(Scrollable))
            .first);
    await tester.pumpAndSettle();
    expect(find.textContaining("n'est pas un diagnostic"), findsWidgets);
    expect(
        find.textContaining(
            RegExp('fongicide|pesticide', caseSensitive: false)),
        findsNothing);
    // Bouton de partage (photo + catégorie + score) sur la fiche.
    expect(find.byKey(const Key('share-sheet')), findsOneWidget);
    expect(find.byTooltip('Partager'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('notes-field')), 'feuille du bas');
    await tester.ensureVisible(find.byKey(const Key('save-observation')));
    await tester.tap(find.byKey(const Key('save-observation')));
    await tester.pumpAndSettle();

    // Test 3 : l’observation est dans l’historique
    expect(find.byKey(const Key('history-count')),
        findsOneWidget); // onglet Historique
    expect(find.text('feuille du bas'), findsOneWidget);
    expect(find.textContaining('Taches visibles · Image 03'), findsOneWidget);
    expect(store.observations, hasLength(1));
  });

  testWidgets('historique : filtre, modification et suppression',
      (tester) async {
    final store = await pumpApp(tester);
    final results = {
      'leaf_01': const AnalysisResult(
          category: _saine, score: 0.8, mode: AnalysisMode.simulation),
      'leaf_03': const AnalysisResult(
          category: _taches, score: 0.8, mode: AnalysisMode.simulation),
    };
    for (final e in results.entries) {
      await tester.runAsync(
          () => store.add(imageId: e.key, result: e.value, notes: e.key));
    }
    // L'accueil a des boutons photo en plus : on fait défiler la liste.
    await tester.scrollUntilVisible(find.byKey(const Key('open-history')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history-count')), findsOneWidget);
    expect(find.text('2 / 2 observation(s)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('filter-taches')));
    await tester.tap(find.byKey(const Key('filter-taches')));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 observation(s)'), findsOneWidget);
    expect(find.text('leaf_03'), findsOneWidget);
    expect(find.text('leaf_01'), findsNothing);

    // modifier la note
    await tester.tap(find.text('leaf_03'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('edit-notes-field')), 'note modifiée');
    await tester.tap(find.byKey(const Key('confirm-edit')));
    await tester.pumpAndSettle();
    expect(find.text('note modifiée'), findsOneWidget);

    // supprimer
    final id = store.observations.firstWhere((o) => o.imageId == 'leaf_03').id;
    await tester.tap(find.byKey(Key('delete-$id')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune observation ne correspond aux filtres.'),
        findsOneWidget);
    expect(store.observations, hasLength(1));
  });

  testWidgets('mode modèle réel : probabilités et validation affichées',
      (tester) async {
    final classifier = FakeClassifier();
    await pumpApp(tester,
        settings: AnalysisSettings()..mode = AnalysisMode.model,
        classifier: classifier);
    await tester.tap(find.byKey(const Key('start-observation')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tile-leaf_03')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('analyse-button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('run-analysis')));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('run-analysis')));
      await Future.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(classifier.calls, 1);
    expect(find.textContaining('modèle IA expérimental'), findsWidgets);
    expect(find.text('Confiance du modèle'), findsOneWidget);
    expect(find.byKey(const Key('validation-text')), findsOneWidget);
    expect(find.textContaining('Concorde'), findsOneWidget);
  });

  testWidgets('image manquante : affichage de remplacement', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: LeafImage(
                assetPath: 'assets/leaves/absente.jpg',
                width: 100,
                height: 100))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('missing-image')), findsOneWidget);
    expect(find.text('Image introuvable'), findsOneWidget);
  });

  testWidgets('premier lancement : avertissement à accepter avant de commencer',
      (tester) async {
    await pumpApp(tester, onboardingDone: false);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
    }
    final start = tester
        .widget<ButtonStyleButton>(find.byKey(const Key('onboarding-start')));
    expect(start.onPressed, isNull);
    await tester.tap(find.byKey(const Key('onboarding-accept')));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-start')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-observation')), findsOneWidget);
  });

  testWidgets('mode sombre et écran statistiques', (tester) async {
    final store = await pumpApp(tester);
    await tester.runAsync(() => store.add(
        imageId: 'leaf_03',
        result: const AnalysisResult(
            category: _taches, score: 0.8, mode: AnalysisMode.simulation)));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('toggle-theme')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(
        Theme.of(tester.element(find.byKey(const Key('start-observation'))))
            .brightness,
        Brightness.dark);

    await tester.tap(find.text('Statistiques')); // barre de navigation
    await tester.pumpAndSettle();
    expect(find.text('Statistiques'), findsWidgets);
    expect(
        find.descendant(
            of: find.byKey(const Key('stats-total')), matching: find.text('1')),
        findsOneWidget);
    expect(find.textContaining('Catégorie la plus observée : Taches visibles'),
        findsOneWidget);
  });

  testWidgets('export CSV de l’historique', (tester) async {
    final store = await pumpApp(tester);
    await tester.runAsync(() => store.add(
        imageId: 'leaf_01',
        notes: 'serre 2',
        result: const AnalysisResult(
            category: _saine, score: 0.8, mode: AnalysisMode.simulation)));
    // L'accueil a des boutons photo en plus : on fait défiler la liste.
    await tester.scrollUntilVisible(find.byKey(const Key('open-history')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    expect(find.text("Aujourd'hui"),
        findsNWidgets(2)); // filtre + en-tête de groupe
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('export-history')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Export de 1 observation(s)'), findsOneWidget);
    expect(find.textContaining('serre 2'), findsWidgets);
  });

  testWidgets(
      'guide : « Passer » mène à l’avertissement, puis revoir depuis l’accueil',
      (tester) async {
    await pumpApp(tester, onboardingDone: false);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();
    expect(find.text('Avant de commencer'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-accept')));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-start')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-guide')));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue dans PlantDoctor AI'), findsOneWidget);
    // déjà accepté : « Passer » ramène directement à l'application
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-skip')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-observation')), findsOneWidget);
  });

  testWidgets('accueil : boutons caméra et galerie du téléphone',
      (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('take-photo')), findsOneWidget);
    expect(find.byKey(const Key('import-photo')), findsOneWidget);
    expect(find.text('Prendre une photo'), findsOneWidget);
    expect(find.text('Importer depuis la galerie'), findsOneWidget);
  });
}

const _saine = LeafCategory.saine;
const _taches = LeafCategory.taches;
