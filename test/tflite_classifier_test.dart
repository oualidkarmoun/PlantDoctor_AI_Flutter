import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/services/tflite_leaf_classifier.dart';
import 'package:tflite_flutter/tflite_flutter.dart' show TensorType;

/// Tests de la partie IA qui ne demandent pas le moteur TFLite natif
/// (le vrai modèle est testé sur téléphone : integration_test/).
void main() {
  group('lecture de la sortie du modèle', () {
    test('float32 : 3 probabilités lues depuis 12 octets', () {
      final raw = Float32List.fromList([0.7, 0.2, 0.1]).buffer.asUint8List();
      expect(raw.length, 12); // la taille qui faisait planter l'app
      final v = TfliteLeafClassifier.readOutput(raw, TensorType.float32, 0, 0);
      expect(v.length, 3);
      expect(v[0], closeTo(0.7, 1e-6));
      expect(v[2], closeTo(0.1, 1e-6));
    });

    test('uint8 quantifié : déquantification (q - zero) * scale', () {
      final raw = Uint8List.fromList([255, 0, 128]);
      final v =
          TfliteLeafClassifier.readOutput(raw, TensorType.uint8, 1 / 255, 0);
      expect(v[0], closeTo(1.0, 1e-6));
      expect(v[1], 0);
      expect(v[2], closeTo(128 / 255, 1e-6));
    });

    test('int8 quantifié', () {
      final raw = Int8List.fromList([127, -128]).buffer.asUint8List();
      final v =
          TfliteLeafClassifier.readOutput(raw, TensorType.int8, 1 / 256, -128);
      expect(v[0], closeTo(255 / 256, 1e-6));
      expect(v[1], 0);
    });
  });

  group('probabilités', () {
    test('une sortie softmax reste inchangée', () {
      expect(TfliteLeafClassifier.probabilities([0.6, 0.3, 0.1]),
          [0.6, 0.3, 0.1]);
    });

    test('des logits sont convertis (somme = 1, même ordre)', () {
      final p = TfliteLeafClassifier.probabilities([2.0, -1.0, 0.5]);
      expect(p.reduce((a, b) => a + b), closeTo(1, 1e-9));
      expect(p[0], greaterThan(p[2]));
      expect(p[2], greaterThan(p[1]));
    });
  });

  group('labels du modèle → catégories de l’app', () {
    LeafCategory? map(String l, [Map<String, String> m = const {}]) =>
        TfliteLeafClassifier.mapLabel(l, m);

    test('labels actuels (labels.txt)', () {
      expect(map('saine'), LeafCategory.saine);
      expect(map('taches'), LeafCategory.taches);
      expect(map('jaunissement'), LeafCategory.jaunissement);
      expect(map('autre'), isNull); // « ce n'est pas une feuille »
    });

    test('labels PlantVillage', () {
      expect(map('Tomato___healthy'), LeafCategory.saine);
      expect(map('Tomato___Early_blight'), LeafCategory.taches);
      expect(map('Tomato___Tomato_Yellow_Leaf_Curl_Virus'),
          LeafCategory.jaunissement);
      expect(map('Background_without_leaves'), isNull);
    });

    test('label_map du fichier de config prioritaire', () {
      expect(map('Tomato___Early_blight', {'tomato___early_blight': 'saine'}),
          LeafCategory.saine);
      expect(() => map('x', {'x': 'inconnu'}), throwsStateError);
    });
  });
}
