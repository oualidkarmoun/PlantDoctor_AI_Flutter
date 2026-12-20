import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/leaf_classifier.dart';

ClassifierOutput out(double s, double t, double j) => ClassifierOutput({
      LeafCategory.saine: s,
      LeafCategory.taches: t,
      LeafCategory.jaunissement: j,
    }, Duration.zero);

void main() {
  test('saine seulement si saine > taches + jaunissement', () {
    // saine est la plus haute (45 %) mais la feuille est malade à 55 %.
    final r = resultFromModel(out(0.45, 0.20, 0.35));
    expect(r.category, LeafCategory.jaunissement);
    expect(r.isHealthy, isFalse);
    expect(r.score, closeTo(0.55, 1e-9));
  });

  test('vraie feuille saine', () {
    final r = resultFromModel(out(0.90, 0.06, 0.04));
    expect(r.category, LeafCategory.saine);
    expect(r.score, closeTo(0.90, 1e-9));
    expect(r.secondaryDisease, isNull);
  });

  test('jaunissement + taches : parts et maladie secondaire', () {
    final r = resultFromModel(out(0.10, 0.36, 0.54));
    expect(r.category, LeafCategory.jaunissement);
    expect(r.diseaseShares[LeafCategory.jaunissement], closeTo(0.6, 1e-9));
    expect(r.diseaseShares[LeafCategory.taches], closeTo(0.4, 1e-9));
    expect(r.secondaryDisease, LeafCategory.taches);
  });

  test('pas de maladie secondaire si elle est faible', () {
    final r = resultFromModel(out(0.05, 0.10, 0.85));
    expect(r.category, LeafCategory.jaunissement);
    expect(r.secondaryDisease, isNull);
  });
}
