/// Une image de feuille de la galerie (jeu d'essai local).
class LeafSample {
  final String id;
  final String assetPath;

  /// Catégorie prédéfinie : 'Feuille saine', 'Taches visibles' ou 'Jaunissement'.
  final String simulatedCategory;
  final List<String> visualSigns;

  const LeafSample({
    required this.id,
    required this.assetPath,
    required this.simulatedCategory,
    required this.visualSigns,
  });

  /// Nom affiché : "leaf_03" -> "Image 03".
  String get displayName => 'Image ${id.replaceAll(RegExp(r'[^0-9]'), '')}';
}
