import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/photo_service.dart';
import 'package:plant_doctor_ai/services/observation_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('la photo est recadrée sur le cadre (carré central 80 %)', () {
    final photo = img.Image(width: 1000, height: 600);
    final jpg = img.encodeJpg(photo);
    final cropped = img.decodeJpg(cropToFrameJpg(jpg))!;
    expect(cropped.width, 480); // 0.8 × 600
    expect(cropped.height, 480);
  });

  test('une grande photo est réduite à 1024 px maximum', () {
    final photo = img.Image(width: 3000, height: 4000);
    final cropped = img.decodeJpg(cropToFrameJpg(img.encodeJpg(photo)))!;
    expect(cropped.width, 1024);
    expect(cropped.height, 1024);
  });

  test('le chemin d’une photo réelle est gardé dans l’historique', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ObservationStore();
    await store.load();
    await store.add(
        imageId: 'photo',
        imagePath: '/data/user/0/app/photos/photo_1.jpg',
        result:
            const AnalysisResult(category: LeafCategory.saine, score: 0.9));

    final reloaded = ObservationStore(); // redémarrage de l'app
    await reloaded.load();
    expect(reloaded.observations.single.imagePath,
        '/data/user/0/app/photos/photo_1.jpg');
  });
}
