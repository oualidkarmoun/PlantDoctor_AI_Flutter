import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/data/category_sheet_contents.dart';
import 'package:plant_doctor_ai/data/leaf_catalog.dart';
import 'package:plant_doctor_ai/data/simulation_rules.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/screens/demarrage/onboarding_screen.dart';
import 'package:plant_doctor_ai/services/ia/leaf_classifier.dart';

void main() {
  test('le catalogue contient au moins 6 images, ids uniques, 3 catégories',
      () {
    expect(leafCatalog.length, greaterThanOrEqualTo(6));
    expect(leafCatalog.map((s) => s.id).toSet().length, leafCatalog.length);
    expect(leafCatalog.map((s) => s.simulatedCategory).toSet(),
        LeafCategory.values.toSet());
  });

  test('Test 2 : la catégorie simulée correspond aux données locales', () {
    for (final s in leafCatalog) {
      final r = simulateAnalysis(s);
      expect(r.category, s.simulatedCategory, reason: s.id);
      expect(r.isSimulation, isTrue);
      expect(r.matchesLocalData, isTrue);
    }
  });

  test('exemple du sujet : Image 03 -> taches visibles (simulation)', () {
    final s = findSample('leaf_03')!;
    expect(s.displayName, 'Image 03');
    expect(simulateAnalysis(s).category, LeafCategory.taches);
  });

  test('le score fictif est stable et entre 0.70 et 0.95', () {
    for (final s in leafCatalog) {
      final a = fictiveScore(s.id), b = fictiveScore(s.id);
      expect(a, b);
      expect(a, inInclusiveRange(0.70, 0.95));
    }
  });

  test('image inconnue -> null (pas de plantage)', () {
    expect(findSample('leaf_99'), isNull);
  });

  test('Test 4 : les fiches ne prescrivent aucun traitement', () {
    final forbidden = RegExp(
        r'fongicide|pesticide|insecticide|herbicide|bouillie|cuivre|soufre|dose|pulvéris|traiter avec|appliquer',
        caseSensitive: false);
    for (final sheet in categorySheets.values) {
      final text = [
        sheet.summary,
        ...sheet.visibleSymptoms,
        ...sheet.limits,
        ...sheet.verificationTips
      ].join(' ');
      expect(forbidden.hasMatch(text), isFalse, reason: text);
    }
    expect(categorySheets.keys.toSet(), LeafCategory.values.toSet());
    // le guide d'utilisation non plus
    for (final step in guideSteps) {
      final text =
          [step.title, step.intro, ...step.howTo.map((h) => h.$2)].join(' ');
      expect(forbidden.hasMatch(text), isFalse, reason: text);
    }
  });

  test('résultat du modèle : meilleure classe, validation, confiance faible',
      () {
    const out = ClassifierOutput({
      LeafCategory.saine: 0.5,
      LeafCategory.taches: 0.3,
      LeafCategory.jaunissement: 0.2,
    }, Duration.zero);
    final r = resultFromModel(out, expected: LeafCategory.taches);
    expect(r.category, LeafCategory.saine);
    expect(r.mode, AnalysisMode.model);
    expect(r.matchesLocalData, isFalse);
    expect(r.isLowConfidence, isTrue);
  });
}
