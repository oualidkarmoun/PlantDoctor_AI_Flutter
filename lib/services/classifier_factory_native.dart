import 'leaf_classifier.dart';
import 'leaf_detector.dart';
import 'mlkit_leaf_detector.dart';
import 'tflite_leaf_classifier.dart';

LeafClassifier createLeafClassifier() => TfliteLeafClassifier();

/// Android / iOS : vérification « est-ce une plante ? » avec Google ML Kit.
LeafDetector createLeafDetector() => MlKitLeafDetector();
