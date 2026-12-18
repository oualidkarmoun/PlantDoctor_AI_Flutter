import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/leaf_category.dart';
import 'leaf_classifier.dart';

/// Normalisation appliquée aux pixels avant de les donner au modèle.
enum PixelNormalization {
  /// Pixels bruts 0..255 (normalisation intégrée au modèle, cas de notre MobileNetV2).
  raw255,

  /// 0..1 (pixel / 255).
  zeroOne,

  /// -1..1 (pixel / 127.5 - 1), style MobileNet / Inception.
  minusOneOne,

  /// Moyenne / écart-type ImageNet (style PyTorch / torchvision).
  imagenet,
}

/// Classifieur TFLite **adaptable** : il s'ajuste tout seul au modèle fourni.
///
/// Lu automatiquement dans le fichier .tflite :
///  * la taille d'entrée (224x224, 256x256, 299x299…) ;
///  * le nombre de canaux (RGB ou niveaux de gris) et l'ordre NHWC / NCHW ;
///  * le type (float32, uint8 ou int8 quantifié) ;
///  * le nombre de sorties. Softmax appliqué si le modèle sort des logits.
///
/// Les labels de `labels.txt` peuvent être quelconques (ex. les 38 classes de
/// PlantVillage) : chaque label est rangé dans une des 3 catégories de l'app
/// (voir [mapLabel]) et les probabilités d'une même catégorie sont additionnées.
///
/// Optionnel : `assets/model/model_config.json` pour forcer des réglages :
/// ```json
/// {
///   "model_file": "assets/model/mon_modele.tflite",
///   "normalization": "0_255" | "0_1" | "-1_1" | "imagenet",
///   "label_map": { "Tomato___Late_blight": "taches", "Background": "autre" }
/// }
/// ```
class TfliteLeafClassifier implements LeafClassifier {
  static const defaultModelAsset = 'assets/model/plantdoctor_mnv2.tflite';
  static const labelsAsset = 'assets/model/labels.txt';
  static const configAsset = 'assets/model/model_config.json';

  Interpreter? _interpreter;

  /// Une entrée par sortie du modèle : la catégorie, ou null pour `autre`.
  List<LeafCategory?> _labels = const [];

  PixelNormalization _normalization = PixelNormalization.raw255;
  int _height = 224;
  int _width = 224;
  int _channels = 3;
  bool _channelsFirst = false;
  TensorType _inputType = TensorType.float32;
  double _inScale = 0;
  int _inZero = 0;

  @override
  bool get isReady => _interpreter != null;

  @override
  Future<void> load() async {
    if (_interpreter != null) return;

    final config = await _loadConfig();
    _normalization = _parseNormalization(config['normalization']);
    final customMap = <String, String>{
      for (final e in ((config['label_map'] as Map?) ?? const {}).entries)
        e.key.toString().trim().toLowerCase(): e.value.toString(),
    };

    final labelsTxt = await rootBundle.loadString(labelsAsset);
    _labels = labelsTxt
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .map((l) => mapLabel(l, customMap))
        .toList();

    final modelAsset = (config['model_file'] as String?) ?? defaultModelAsset;
    final interpreter = await Interpreter.fromAsset(modelAsset,
        options: InterpreterOptions()..threads = 2);

    // --- Entrée -------------------------------------------------------------
    final input = interpreter.getInputTensor(0);
    final shape = input.shape;
    if (shape.length != 4) {
      interpreter.close();
      throw StateError('Entrée du modèle non supportée : $shape '
          '(attendu [1, H, W, C] ou [1, C, H, W])');
    }
    // NCHW (export PyTorch) si la 2e dimension est 1 ou 3 et pas la dernière.
    _channelsFirst =
        (shape[1] == 1 || shape[1] == 3) && !(shape[3] == 1 || shape[3] == 3);
    if (_channelsFirst) {
      _channels = shape[1];
      _height = shape[2];
      _width = shape[3];
    } else {
      _height = shape[1];
      _width = shape[2];
      _channels = shape[3];
    }
    _inputType = input.type;
    _inScale = input.params.scale;
    _inZero = input.params.zeroPoint;
    if (_inputType != TensorType.float32 &&
        _inputType != TensorType.uint8 &&
        _inputType != TensorType.int8) {
      interpreter.close();
      throw StateError('Type d’entrée non supporté : $_inputType');
    }

    // --- Sortie -------------------------------------------------------------
    final outCount = interpreter.getOutputTensor(0).numElements();
    if (outCount != _labels.length) {
      interpreter.close();
      throw StateError('Le modèle a $outCount sorties mais labels.txt contient '
          '${_labels.length} lignes : il faut une ligne par sortie, dans le même ordre.');
    }

    _interpreter = interpreter;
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
        width: _width,
        height: _height,
        interpolation: img.Interpolation.linear);

    final inputBytes = _buildInput(resized);

    final sw = Stopwatch()..start();
    interpreter.runInference([inputBytes]);
    sw.stop();

    final outTensor = interpreter.getOutputTensor(0);
    // Le tampon doit avoir EXACTEMENT la taille de la sortie (en octets),
    // sinon tflite_flutter lève « Output object shape mismatch ».
    final raw = Uint8List(outTensor.numBytes());
    outTensor.copyTo(raw);
    final scores = probabilities(readOutput(raw, outTensor.type,
        outTensor.params.scale, outTensor.params.zeroPoint));
    if (scores.length != _labels.length) {
      throw StateError('Le modèle a renvoyé ${scores.length} valeurs, '
          'labels.txt en attend ${_labels.length}.');
    }

    final probs = {for (final c in LeafCategory.values) c: 0.0};
    double? notLeaf;
    for (var i = 0; i < _labels.length; i++) {
      final c = _labels[i];
      if (c == null) {
        notLeaf = (notLeaf ?? 0) + scores[i];
      } else {
        probs[c] = probs[c]! + scores[i];
      }
    }
    return ClassifierOutput(probs, sw.elapsed, notLeafProbability: notLeaf);
  }

  @override
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }

  // ---------------------------------------------------------------------------

  /// Range un label du modèle dans une catégorie de l'app (null = `autre`).
  ///
  /// Ordre : 1) `label_map` du fichier de config, 2) nom exact d'une catégorie
  /// (`saine`, `taches`, `jaunissement`, `autre`), 3) mots-clés, 4) par défaut
  /// une maladie quelconque = `taches`.
  static LeafCategory? mapLabel(String label,
      [Map<String, String> customMap = const {}]) {
    final key = label.trim().toLowerCase();
    final forced = customMap[key];
    if (forced != null) {
      if (forced.trim() == notLeafLabel) return null;
      return LeafCategoryInfo.fromName(forced) ??
          (throw StateError(
              'label_map : « $forced » n’est pas saine / taches / jaunissement / autre'));
    }
    if (key == notLeafLabel) return null;
    final exact = LeafCategoryInfo.fromName(key);
    if (exact != null) return exact;

    bool has(List<String> words) => words.any(key.contains);
    if (has(const [
      'background',
      'not_leaf',
      'notleaf',
      'non_feuille',
      'other',
      'unknown',
      'no_leaf',
      'nothing'
    ])) {
      return null;
    }
    if (has(const ['healthy', 'sain', 'normal'])) return LeafCategory.saine;
    if (has(const [
      'yellow',
      'jaun',
      'chlorosis',
      'greening',
      'curl',
      'mosaic',
      'virus',
      'haunglongbing'
    ])) {
      return LeafCategory.jaunissement;
    }
    return LeafCategory.taches;
  }

  Future<Map<String, dynamic>> _loadConfig() async {
    try {
      final txt = await rootBundle.loadString(configAsset);
      final json = jsonDecode(txt);
      return json is Map<String, dynamic> ? json : const {};
    } catch (_) {
      return const {}; // pas de fichier de config : réglages par défaut
    }
  }

  static PixelNormalization _parseNormalization(Object? v) {
    switch (v?.toString().trim()) {
      case '0_1':
        return PixelNormalization.zeroOne;
      case '-1_1':
        return PixelNormalization.minusOneOne;
      case 'imagenet':
        return PixelNormalization.imagenet;
      default:
        return PixelNormalization.raw255;
    }
  }

  static const _mean = [0.485, 0.456, 0.406];
  static const _std = [0.229, 0.224, 0.225];

  double _normalize(double pixel, int channel) {
    switch (_normalization) {
      case PixelNormalization.raw255:
        return pixel;
      case PixelNormalization.zeroOne:
        return pixel / 255.0;
      case PixelNormalization.minusOneOne:
        return pixel / 127.5 - 1.0;
      case PixelNormalization.imagenet:
        final c = channel.clamp(0, 2);
        return (pixel / 255.0 - _mean[c]) / _std[c];
    }
  }

  /// Construit le tenseur d'entrée en octets bruts, au format du modèle.
  Uint8List _buildInput(img.Image image) {
    final n = _height * _width * _channels;
    final values = Float64List(n);
    for (var y = 0; y < _height; y++) {
      for (var x = 0; x < _width; x++) {
        final p = image.getPixel(x, y);
        final rgb = _channels == 1
            ? [0.299 * p.r + 0.587 * p.g + 0.114 * p.b]
            : [p.r.toDouble(), p.g.toDouble(), p.b.toDouble()];
        for (var c = 0; c < _channels; c++) {
          final idx = _channelsFirst
              ? c * _height * _width + y * _width + x
              : (y * _width + x) * _channels + c;
          values[idx] = rgb[c];
        }
      }
    }

    // Canal (R, G, B…) de la valeur n° i, selon l'ordre NHWC / NCHW.
    int channelOf(int i) =>
        _channelsFirst ? i ~/ (_height * _width) : i % _channels;

    switch (_inputType) {
      case TensorType.uint8:
        // Modèle quantifié uint8 : pixels 0..255 directement.
        return Uint8List.fromList(
            [for (final v in values) v.round().clamp(0, 255)]);
      case TensorType.int8:
        final out = Int8List(n);
        for (var i = 0; i < n; i++) {
          final q = _inScale > 0
              ? (_normalize(values[i], channelOf(i)) / _inScale + _inZero)
                  .round()
              : values[i].round() - 128;
          out[i] = q.clamp(-128, 127);
        }
        return out.buffer.asUint8List();
      default:
        final out = Float32List(n);
        for (var i = 0; i < n; i++) {
          out[i] = _normalize(values[i], channelOf(i));
        }
        return out.buffer.asUint8List();
    }
  }

  /// Lit la sortie brute (float32 ou quantifiée) en valeurs réelles.
  @visibleForTesting
  static List<double> readOutput(
      Uint8List raw, TensorType type, double scale, int zero) {
    double deq(int q) => scale > 0 ? (q - zero) * scale : q / 255.0;
    switch (type) {
      case TensorType.uint8:
        return [for (final q in raw) deq(q)];
      case TensorType.int8:
        return [
          for (final q in raw.buffer.asInt8List(raw.offsetInBytes, raw.length))
            deq(q)
        ];
      case TensorType.float32:
        return raw.buffer
            .asFloat32List(raw.offsetInBytes, raw.length ~/ 4)
            .map((v) => v.toDouble())
            .toList();
      default:
        throw StateError('Type de sortie non supporté : $type');
    }
  }

  /// Si la sortie n'est pas déjà une distribution de probabilités, applique softmax.
  @visibleForTesting
  static List<double> probabilities(List<double> v) {
    final sum = v.fold<double>(0, (a, b) => a + b);
    final isProba = v.every((x) => x >= 0 && x <= 1) && (sum - 1).abs() < 0.05;
    if (isProba) return v;
    final m = v.reduce(math.max);
    final exps = v.map((x) => math.exp(x - m)).toList();
    final s = exps.fold<double>(0, (a, b) => a + b);
    return exps.map((e) => e / s).toList();
  }
}
