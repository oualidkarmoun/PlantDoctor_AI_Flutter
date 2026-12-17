/// Étiquette reconnue dans une photo (ex. « Plant », 0.93).
class DetectedLabel {
  final String label;
  final double confidence;
  const DetectedLabel(this.label, this.confidence);
}

/// Résultat de la vérification « est-ce une feuille ? ».
class LeafCheck {
  final bool isLeaf;

  /// Ce que le détecteur voit dans l'image, du plus probable au moins probable.
  final List<DetectedLabel> labels;

  /// Photo recadrée (carrée) sur la feuille, à donner au modèle de diagnostic
  /// à la place de la photo entière : il a été entraîné sur des feuilles qui
  /// remplissent l'image. null : pas de recadrage utile, garder la photo.
  final String? focusPath;

  const LeafCheck(
      {required this.isLeaf, this.labels = const [], this.focusPath});

  /// Pas de vérification possible (web, tests) : on laisse passer.
  const LeafCheck.skipped()
      : isLeaf = true,
        labels = const [],
        focusPath = null;
}

/// Vérifie qu'une photo contient bien une feuille / une plante AVANT de la
/// donner au classifieur, qui répond toujours saine / taches / jaunissement,
/// même pour un chat.
abstract class LeafDetector {
  Future<LeafCheck> check(String imagePath);
  void dispose();
}

/// Détecteur qui accepte tout (web, tests).
class AcceptAllLeafDetector implements LeafDetector {
  const AcceptAllLeafDetector();

  @override
  Future<LeafCheck> check(String imagePath) async => const LeafCheck.skipped();

  @override
  void dispose() {}
}
