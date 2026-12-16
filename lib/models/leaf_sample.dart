import 'leaf_category.dart';

/// Image de feuille du catalogue local (assets).
class LeafSample {
  final String id;
  final String assetPath;
  final LeafCategory simulatedCategory;
  final List<String> visualSigns;

  /// Informations de traçabilité (provenance légale de l'image).
  final String plant;
  final String sourceClass;
  final String sourceFile;

  const LeafSample({
    required this.id,
    required this.assetPath,
    required this.simulatedCategory,
    required this.visualSigns,
    required this.plant,
    required this.sourceClass,
    required this.sourceFile,
  });

  /// Numéro affiché à l'utilisateur ("Image 03").
  String get displayName => 'Image ${id.replaceAll(RegExp(r'[^0-9]'), '')}';
}
