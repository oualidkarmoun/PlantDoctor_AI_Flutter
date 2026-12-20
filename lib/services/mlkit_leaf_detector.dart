import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image/image.dart' as img;

import 'leaf_crop.dart';
import 'leaf_detector.dart';

/// Détecteur « feuille ou pas » basé sur Google ML Kit Image Labeling.
///
/// Le modèle de base de ML Kit est EMBARQUÉ dans l'application : il fonctionne
/// hors ligne et sans les services Google Play (téléphones Huawei récents).
/// Il reconnaît ~400 étiquettes générales (Cat, Car, Plant, Flower…).
/// La photo est acceptée si une étiquette « végétale » est reconnue avec
/// une confiance suffisante.
///
/// ML Kit décrit TOUTE la photo : quand le fond prend plus de place que la
/// feuille (feuille posée sur un tissu, une table…), il répond « Textile »,
/// « Wool »… et l'étiquette « Plant » reste trop faible. Dans ce cas on
/// cherche la zone verte de la photo, on recadre dessus et on redemande à
/// ML Kit (deuxième passe).
class MlKitLeafDetector implements LeafDetector {
  /// Étiquettes ML Kit qui indiquent une feuille / une plante.
  static const plantLabels = {
    'Plant',
    'Flower',
    'Vegetable',
    'Tree',
    'Garden',
    'Moss',
    'Grass',
    'Petal',
    'Herb',
    'Leaf',
    'Flora',
    'Houseplant',
    'Shrub',
    'Groundcover',
    'Jungle',
    'Forest',
    'Lawn',
    'Field',
    'Fruit',
  };

  /// Confiance minimale de l'étiquette végétale pour accepter la photo.
  /// 0,3 et non 0,5 : une feuille de pommier saine (PlantVillage, fond uni)
  /// sortait à « Plant 49 % » ; les objets testés (scène, graphique) n'ont
  /// eux AUCUNE étiquette végétale au-dessus de 30 %.
  static const double plantThreshold = 0.3;

  /// Part minimale de la photo (en pixels) VRAIMENT verte pour l'accepter
  /// même si ML Kit ne dit pas « Plant ». Gros plan d'une feuille : ML Kit
  /// répond souvent « Pattern » ou « Texture », alors que la photo est
  /// presque entièrement verte.
  ///
  /// Seul le vert compte ici ([isGreenColor]), pas le jaune : sinon une
  /// table en bois, un carton ou un mur beige (« Pattern 80 %, Metal 46 % »)
  /// étaient acceptés comme des feuilles sans l'avis de ML Kit.
  static const double leafColorRatio = 0.25;

  /// Le recadrage n'est tenté que s'il retire vraiment du fond.
  static const double maxCropArea = 0.85;

  final ImageLabeler _labeler =
      ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.3));

  static bool _hasPlant(List<DetectedLabel> labels) => labels.any(
      (l) => plantLabels.contains(l.label) && l.confidence >= plantThreshold);

  Future<List<DetectedLabel>> _label(String path) async {
    final labels = await _labeler.processImage(InputImage.fromFilePath(path));
    labels.sort((a, b) => b.confidence.compareTo(a.confidence));
    return [for (final l in labels) DetectedLabel(l.label, l.confidence)];
  }

  @override
  Future<LeafCheck> check(String imagePath) async {
    // Recadrage carré sur la zone verte (hors du fil principal) : sert à la
    // 2e passe ML Kit ET au modèle de diagnostic.
    final (cropPath, trueGreenRatio) =
        await Isolate.run(() => _cropToGreen(imagePath));

    // Passe 1 : la photo entière. Acceptée si ML Kit voit une plante, ou si
    // la photo est en bonne partie verte (gros plan : ML Kit répond alors
    // souvent « Pattern » ou « Texture »).
    final full = await _label(imagePath);
    if (_hasPlant(full) || trueGreenRatio >= leafColorRatio) {
      return LeafCheck(isLeaf: true, labels: full, focusPath: cropPath);
    }

    // Passe 2 : la photo recadrée sur la feuille.
    if (cropPath == null) return LeafCheck(isLeaf: false, labels: full);
    final cropped = await _label(cropPath);
    if (_hasPlant(cropped)) {
      return LeafCheck(isLeaf: true, labels: cropped, focusPath: cropPath);
    }
    _deleteCrop(cropPath);
    return LeafCheck(isLeaf: false, labels: full);
  }

  static void _deleteCrop(String path) {
    try {
      File(path).parent.deleteSync(recursive: true);
    } catch (_) {}
  }

  /// Recadre la photo sur la zone verte (en carré) et l'enregistre dans un
  /// fichier temporaire. Renvoie null s'il n'y a pas de zone verte ou si le
  /// recadrage ne retirerait presque rien. Renvoie aussi la part de la photo
  /// qui est vraiment verte (0..1). Exécuté hors du fil principal.
  static Future<(String?, double)> _cropToGreen(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return (null, 0.0);
    final image = img.bakeOrientation(decoded); // photo dans le bon sens

    final found = findGreenRegion(image);
    if (found == null) return (null, 0.0);
    final ratio = found.trueGreenRatio;
    final region = found.squared(image.width, image.height);
    final area = (region.width * region.height) / (image.width * image.height);
    if (area > maxCropArea) return (null, ratio);

    var crop = img.copyCrop(image,
        x: region.x, y: region.y, width: region.width, height: region.height);
    final longest = math.max(crop.width, crop.height);
    if (longest > 1024) {
      final s = 1024 / longest;
      crop = img.copyResize(crop,
          width: (crop.width * s).round(), height: (crop.height * s).round());
    }
    final dir = await Directory.systemTemp.createTemp('leaf_crop');
    final out = File('${dir.path}/crop.jpg');
    await out.writeAsBytes(img.encodeJpg(crop, quality: 90));
    return (out.path, ratio);
  }

  @override
  void dispose() => _labeler.close();
}
