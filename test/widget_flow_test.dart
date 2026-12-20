import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/main.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/screens/analysis_screen.dart';
import 'package:plant_doctor_ai/services/app_preferences.dart';
import 'package:plant_doctor_ai/services/leaf_detector.dart';
import 'package:plant_doctor_ai/services/observation_store.dart';
import 'package:plant_doctor_ai/widgets/leaf_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<ObservationStore> pumpApp(WidgetTester tester,
    {FakeClassifier? classifier, bool onboardingDone = true}) async {
  // Taille d'un téléphone (360 x 800 dp)
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = ObservationStore();
  await tester.runAsync(store.load);
  await tester.pumpWidget(PlantDoctorApp(
      store: store,
      classifier: classifier ?? FakeClassifier(),
      preferences: AppPreferences(onboardingDone: onboardingDone),
      showSplash: false,
      showGuide: !onboardingDone));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Test 1 : la galerie ouvre les photos du téléphone',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Galerie')); // barre de navigation
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gallery-pick')), findsOneWidget);
    expect(find.byKey(const Key('gallery-pick-card')), findsOneWidget);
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

  testWidgets('Tests 2-3-4 : photo -> modèle IA -> fiche -> historique',
      (tester) async {
    final classifier = FakeClassifier();
    final store = await pumpApp(tester, classifier: classifier);
    final photo = (await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('pd_test');
      final f = File('${dir.path}/feuille.jpg');
      await f.writeAsBytes([0, 1, 2, 3]);
      return f.path;
    }))!;

    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(
            builder: (_) => AnalysisScreen(
                photoPath: photo, minLoadingTime: Duration.zero)));
    await tester.pumpAndSettle();
    expect(find.text('MODÈLE IA'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('run-analysis')));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('run-analysis')));
      await Future.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();

    // Test 2 : résultat du modèle ; Test 4 : aucune mention de simulation
    expect(classifier.calls, 1);
    expect(find.text('Confiance du modèle'), findsNothing);
    expect(find.text('Taches visibles'), findsWidgets);
    expect(find.textContaining(RegExp('simulation', caseSensitive: false)),
        findsNothing);
    expect(find.textContaining('diagnostic'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('open-sheet')));
    await tester.tap(find.byKey(const Key('open-sheet')));
    await tester.pumpAndSettle();
    expect(find.text("Fiche d'observation"), findsOneWidget);
    expect(find.textContaining('diagnostic'), findsNothing);
    expect(
        find.textContaining(
            RegExp('fongicide|pesticide', caseSensitive: false)),
        findsNothing);

    // Bouton de partage (photo + catégorie + score) sur la fiche.
    await tester.scrollUntilVisible(find.byKey(const Key('share-sheet')), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('share-sheet')), findsOneWidget);
    expect(find.byTooltip('Partager'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('notes-field')), 'feuille du bas');
    await tester.ensureVisible(find.byKey(const Key('save-observation')));
    await tester.tap(find.byKey(const Key('save-observation')));
    await tester.pumpAndSettle();

    // Test 3 : l’observation est dans l’historique
    expect(find.byKey(const Key('history-count')), findsOneWidget);
    expect(find.textContaining('feuille du bas'), findsOneWidget);
    expect(find.text('Taches visibles'), findsWidgets);
    expect(store.observations, hasLength(1));
    expect(store.observations.single.imagePath, photo);
  });

  testWidgets('nouvelle analyse : « Reprendre la photo » remplace la photo',
      (tester) async {
    final classifier = FakeClassifier();
    await pumpApp(tester, classifier: classifier);
    final (first, second) = (await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('pd_retake');
      final a = File('${dir.path}/premiere.jpg');
      final b = File('${dir.path}/deuxieme.jpg');
      await a.writeAsBytes([0, 1, 2, 3]);
      await b.writeAsBytes([4, 5, 6, 7]);
      return (a.path, b.path);
    }))!;
    var retakes = 0;

    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(
            builder: (_) => AnalysisScreen(
                photoPath: first,
                minLoadingTime: Duration.zero,
                retakePhoto: () async {
                  retakes++;
                  return second;
                })));
    await tester.pumpAndSettle();

    // Le bouton est sous « Lancer l'analyse ».
    final run = find.byKey(const Key('run-analysis'));
    final retake = find.byKey(const Key('retake-photo'));
    expect(retake, findsOneWidget);
    expect(find.text('Reprendre la photo'), findsOneWidget);
    expect(
        tester.getTopLeft(retake).dy, greaterThan(tester.getTopLeft(run).dy));

    await tester.tap(retake);
    await tester.pumpAndSettle();

    // Nouvelle photo, toujours avant l'analyse : rien n'a été analysé.
    expect(retakes, 1);
    expect(classifier.calls, 0);
    expect(find.byKey(const Key('run-analysis')), findsOneWidget);
    expect(find.byKey(const Key('retake-photo')), findsOneWidget);
    expect(tester.widget<AnalysisScreen>(find.byType(AnalysisScreen)).photoPath,
        second);
    // Retour : on revient à l'accueil, pas à l'ancienne photo.
    expect(find.byType(AnalysisScreen), findsOneWidget);
  });

  testWidgets('historique : filtre, modification et suppression',
      (tester) async {
    final store = await pumpApp(tester);
    final results = {
      'leaf_01': const AnalysisResult(category: _saine, score: 0.8),
      'leaf_03': const AnalysisResult(category: _taches, score: 0.8),
    };
    for (final e in results.entries) {
      await tester.runAsync(
          () => store.add(imageId: e.key, result: e.value, notes: e.key));
    }
    await tester.ensureVisible(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history-count')), findsOneWidget);
    expect(find.text('2 observations enregistrées'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('filter-taches')));
    await tester.tap(find.byKey(const Key('filter-taches')));
    await tester.pumpAndSettle();
    expect(find.text('1 sur 2 observations'), findsOneWidget);
    expect(find.textContaining('leaf_03'), findsOneWidget);
    expect(find.textContaining('leaf_01'), findsNothing);

    // modifier la note
    final id3 = store.observations.firstWhere((o) => o.imageId == 'leaf_03').id;
    await tester.tap(find.byKey(Key('edit-$id3')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('edit-notes-field')), 'note modifiée');
    await tester.tap(find.byKey(const Key('confirm-edit')));
    await tester.pumpAndSettle();
    expect(find.textContaining('note modifiée'), findsOneWidget);

    // supprimer
    final id = store.observations.firstWhere((o) => o.imageId == 'leaf_03').id;
    await tester.tap(find.byKey(Key('delete-$id')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune observation ne correspond aux filtres.'),
        findsOneWidget);
    expect(store.observations, hasLength(1));
  });

  testWidgets('image manquante : affichage de remplacement', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: LeafImage(
                assetPath: 'assets/images/absente.jpg',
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
        result: const AnalysisResult(category: _taches, score: 0.8)));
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
        result: const AnalysisResult(category: _saine, score: 0.8)));
    await tester.ensureVisible(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    expect(find.text("Aujourd'hui"), findsOneWidget); // filtre de date
    expect(find.text('AUJOURD’HUI'), findsOneWidget); // en-tête de groupe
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
    expect(find.text('Avant de commencer'), findsWidgets);
    await tester.tap(find.byKey(const Key('onboarding-accept')));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-start')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-guide')));
    await tester.pumpAndSettle();
    expect(find.text('Regardez les feuilles autrement'), findsOneWidget);
    // déjà accepté : « Passer » ramène directement à l'application
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('onboarding-skip')));
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-observation')), findsOneWidget);
  });
  testWidgets('historique : toucher une observation ouvre son analyse',
      (tester) async {
    final store = await pumpApp(tester);
    await tester.runAsync(() => store.add(
        imageId: 'photo',
        notes: 'plant n°4',
        result: const AnalysisResult(
            category: _taches,
            score: 0.82,
            probabilities: {
              LeafCategory.saine: 0.1,
              LeafCategory.taches: 0.82,
              LeafCategory.jaunissement: 0.08,
            },
            inferenceTime: Duration(milliseconds: 37))));
    await tester.ensureVisible(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-history')));
    await tester.pumpAndSettle();

    final id = store.observations.single.id;
    await tester.tap(find.byKey(Key('open-obs-$id')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('observation-detail')), findsOneWidget);
    // La confiance n'est plus affichée (ni score, ni durée d'analyse).
    expect(find.text('Confiance du modèle'), findsNothing);
    expect(find.text('82 %'), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const Key('detail-notes')), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('plant n°4'), findsOneWidget);
    expect(find.byKey(const Key('download-pdf')), findsOneWidget);
  });
  testWidgets('photo refusée : plusieurs étiquettes ML Kit sans clé en double',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = ObservationStore();
    await tester.runAsync(store.load);
    final classifier = FakeClassifier();
    await tester.pumpWidget(PlantDoctorApp(
        store: store,
        classifier: classifier,
        leafDetector: const _RejectDetector(),
        preferences: AppPreferences(onboardingDone: true),
        showSplash: false,
        showGuide: false));
    await tester.pumpAndSettle();
    final photo = (await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('pd_test');
      final f = File('${dir.path}/chat.jpg');
      await f.writeAsBytes([0, 1, 2, 3]);
      return f.path;
    }))!;
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(
            builder: (_) => AnalysisScreen(
                photoPath: photo, minLoadingTime: Duration.zero)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('run-analysis')));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('run-analysis')));
      await Future.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('not-leaf')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('not-leaf-label-$i')), findsOneWidget);
    }
    expect(classifier.calls, 0); // le modèle n'est pas appelé
  });
}

const _saine = LeafCategory.saine;
const _taches = LeafCategory.taches;

/// Détecteur qui refuse toutes les photos (ML Kit voit un chat).
class _RejectDetector implements LeafDetector {
  const _RejectDetector();

  @override
  Future<LeafCheck> check(String imagePath) async => const LeafCheck(
        isLeaf: false,
        labels: [
          DetectedLabel('Cat', 0.92),
          DetectedLabel('Pet', 0.81),
          DetectedLabel('Fur', 0.64),
        ],
      );

  @override
  void dispose() {}
}
