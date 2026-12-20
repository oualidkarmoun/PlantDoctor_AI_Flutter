import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/leaf_detector.dart';
import 'package:plant_doctor_ai/services/mlkit_leaf_detector.dart';
import 'package:plant_doctor_ai/services/tflite_leaf_classifier.dart';

/// Test de la partie IA sur un VRAI téléphone / émulateur Android
/// (TFLite et ML Kit sont du code natif : impossible dans `flutter test`).
///
///   `flutter test integration_test -d ID_DU_TELEPHONE`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Image de test : un ovale vert (≈ feuille) sur fond clair.
  Uint8List leafLikeJpg() {
    final im = img.Image(width: 400, height: 400);
    img.fill(im, color: img.ColorRgb8(235, 235, 230));
    img.fillCircle(im,
        x: 200, y: 200, radius: 150, color: img.ColorRgb8(60, 140, 50));
    return img.encodeJpg(im);
  }

  /// Image de test : un dégradé gris (aucune plante).
  Uint8List greyJpg() {
    final im = img.Image(width: 300, height: 300);
    for (final p in im) {
      final v = (p.x * 255 ~/ 300);
      p
        ..r = v
        ..g = v
        ..b = v;
    }
    return img.encodeJpg(im);
  }

  group('modèle TFLite sur l’appareil', () {
    final classifier = TfliteLeafClassifier();
    tearDownAll(classifier.dispose);

    testWidgets('le modèle se charge', (tester) async {
      await classifier.load();
      expect(classifier.isReady, isTrue);
    });

    testWidgets('classify renvoie 3 probabilités valides', (tester) async {
      await classifier.load();
      final out = await classifier.classify(leafLikeJpg());
      expect(out.probabilities.keys.toSet(), LeafCategory.values.toSet());
      final sum = out.probabilities.values.reduce((a, b) => a + b) +
          (out.notLeafProbability ?? 0);
      expect(sum, closeTo(1, 0.02));
      for (final p in out.probabilities.values) {
        expect(p, inInclusiveRange(0, 1));
      }
    });

    testWidgets('plusieurs analyses de suite sans erreur', (tester) async {
      await classifier.load();
      for (final bytes in [leafLikeJpg(), greyJpg(), leafLikeJpg()]) {
        final out = await classifier.classify(bytes);
        expect(out.probabilities.length, 3);
      }
    });

    testWidgets('une image illisible donne une erreur claire', (tester) async {
      await classifier.load();
      expect(() => classifier.classify(Uint8List.fromList([1, 2, 3])),
          throwsFormatException);
    });
  });

  group('ML Kit : est-ce une plante ?', () {
    final detector = MlKitLeafDetector();
    tearDownAll(detector.dispose);

    Future<String> save(Uint8List bytes, String name) async {
      final dir = await Directory.systemTemp.createTemp('pd_test');
      final f = File('${dir.path}/$name.jpg');
      await f.writeAsBytes(bytes);
      return f.path;
    }

    testWidgets('une feuille sur fond clair est acceptée', (tester) async {
      final check = await detector.check(await save(leafLikeJpg(), 'leaf'));
      expect(check.isLeaf, isTrue);
    });

    testWidgets('gros plan de feuille (tout vert, texturé) accepté',
        (tester) async {
      final im = img.Image(width: 400, height: 400);
      for (final p in im) {
        final n = ((p.x * 7 + p.y * 13) % 40); // nervures / texture
        p
          ..r = 40 + n
          ..g = 110 + n
          ..b = 30 + n ~/ 2;
      }
      final check =
          await detector.check(await save(img.encodeJpg(im), 'closeup'));
      expect(check.isLeaf, isTrue);
    });

    testWidgets('un objet rouge/bleu est refusé', (tester) async {
      final im = img.Image(width: 300, height: 300);
      img.fill(im, color: img.ColorRgb8(200, 30, 40));
      img.fillRect(im,
          x1: 50, y1: 50, x2: 250, y2: 250, color: img.ColorRgb8(30, 60, 200));
      final check =
          await detector.check(await save(img.encodeJpg(im), 'object'));
      expect(check.isLeaf, isFalse);
    });

    testWidgets('une image grise n’est pas une plante', (tester) async {
      final check = await detector.check(await save(greyJpg(), 'grey'));
      expect(check.isLeaf, isFalse);
    });

    /// Objet de couleur chaude (bois, carton, beige, jaune) : ces teintes
    /// sont dans la plage « couleur de feuille » (jaune → vert) mais ce
    /// n'est pas une plante.
    Uint8List warmObjectJpg(int r, int g, int b) {
      final im = img.Image(width: 400, height: 400);
      for (final p in im) {
        final n = ((p.x * 3 + p.y * 5) % 24) - 12; // grain du bois / carton
        p
          ..r = (r + n).clamp(0, 255)
          ..g = (g + n).clamp(0, 255)
          ..b = (b + n).clamp(0, 255);
      }
      return img.encodeJpg(im);
    }

    testWidgets('une table en bois n’est pas une plante', (tester) async {
      final check = await detector
          .check(await save(warmObjectJpg(200, 160, 100), 'bois'));
      expect(check.isLeaf, isFalse, reason: _labels(check));
    });

    testWidgets('un carton beige n’est pas une plante', (tester) async {
      final check = await detector
          .check(await save(warmObjectJpg(220, 200, 160), 'carton'));
      expect(check.isLeaf, isFalse, reason: _labels(check));
    });

    testWidgets('un objet jaune n’est pas une plante', (tester) async {
      final check = await detector
          .check(await save(warmObjectJpg(235, 200, 40), 'jaune'));
      expect(check.isLeaf, isFalse, reason: _labels(check));
    });
  });
}

/// Étiquettes ML Kit lisibles dans le message d'un test qui échoue.
String _labels(LeafCheck c) => c.labels
    .map((l) => '${l.label} ${(l.confidence * 100).round()} %')
    .join(', ');
