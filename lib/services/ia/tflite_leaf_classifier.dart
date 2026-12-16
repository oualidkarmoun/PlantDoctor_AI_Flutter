import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../models/leaf_category.dart';
import 'leaf_classifier.dart';

/// Classifieur réel : MobileNetV2 fine-tuné sur PlantVillage, exporté en TFLite.
///
/// Entrée : [1, 224, 224, 3] float32, pixels RGB bruts 0..255
///          (la normalisation [-1, 1] est intégrée au modèle).
/// Sortie : [1, 3] probabilités (softmax) dans l'ordre de class_labels.txt.
class TfliteLeafClassifier implements LeafClassifier {
  static const modelAsset = 'assets/model/leaf_classifier_mobilenetv2.tflite';
  static const labelsAsset = 'assets/model/class_labels.txt';
  static const inputSize = 224;

  Interpreter? _interpreter;
  List<LeafCategory> _labels = const [];

  @override
  bool get isReady => _interpreter != null;

  @override
  Future<void> load() async {
    if (_interpreter != null) return;
    final labelsTxt = await rootBundle.loadString(labelsAsset);
    _labels = labelsTxt
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .map((l) =>
            LeafCategoryInfo.fromName(l) ??
            (throw StateError('Label inconnu dans class_labels.txt : $l')))
        .toList();
    _interpreter = await Interpreter.fromAsset(modelAsset,
        options: InterpreterOptions()..threads = 2);
  }

  @override
  Future<ClassifierOutput> classify(Uint8List imageBytes) async {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('Modèle non chargé');
    }
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException('Image illisible');
    }
    final resized = img.copyResize(decoded,
        width: inputSize,
        height: inputSize,
        interpolation: img.Interpolation.linear);

    // Tenseur [1][224][224][3] de pixels 0..255
    final input = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final p = resized.getPixel(x, y);
          return [p.r.toDouble(), p.g.toDouble(), p.b.toDouble()];
        }),
      ),
    );
    final output = List.generate(1, (_) => List.filled(_labels.length, 0.0));

    final sw = Stopwatch()..start();
    interpreter.run(input, output);
    sw.stop();

    return ClassifierOutput(
      {for (var i = 0; i < _labels.length; i++) _labels[i]: output[0][i]},
      sw.elapsed,
    );
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
