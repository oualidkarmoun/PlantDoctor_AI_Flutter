import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/models/plant_observation.dart';
import 'package:plant_doctor_ai/services/pdf_report_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final obs = PlantObservation(
    id: '42',
    imageId: 'photo',
    imagePath: null, // photo absente : encart « Image introuvable »
    category: LeafCategory.jaunissement,
    date: DateTime(2026, 12, 17, 14, 5),
    notes: 'feuille du bas, serre n°2',
    score: 0.74,
    probabilities: const {
      LeafCategory.saine: 0.16,
      LeafCategory.taches: 0.10,
      LeafCategory.jaunissement: 0.74,
    },
    inferenceMs: 41,
  );

  test('le rapport PDF est généré', () async {
    final bytes = await PdfReportService.build(obs);
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('nom du fichier PDF', () {
    expect(PdfReportService.fileName(obs),
        'plantdoctor_observation_20261217_1405.pdf');
  });

  test('les probabilités sont relues depuis le JSON', () {
    final back = PlantObservation.tryFromJson(obs.toJson())!;
    expect(back.probabilities[LeafCategory.jaunissement], 0.74);
    expect(back.inferenceMs, 41);
    // Ancien format (sans probabilités) : toujours lisible.
    final old = PlantObservation.tryFromJson({
      'id': '1',
      'imageId': 'photo',
      'category': 'saine',
      'date': '2026-12-01T10:00:00.000',
      'score': 0.9,
    })!;
    expect(old.probabilities, isEmpty);
    expect(old.toResult().probabilities[LeafCategory.saine], 0.9);
  });
}
