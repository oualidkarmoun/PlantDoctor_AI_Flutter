import '../models/leaf_sample.dart';

const List<LeafSample> leafSamples = [
  LeafSample(
    id: 'leaf_001',
    assetPath: 'assets/leaves/tomate_saine.jpg',
    simulatedCategory: 'healthy',
    visualSigns: ['couleur uniforme', 'pas de taches visibles'],
  ),
  LeafSample(
    id: 'leaf_002',
    assetPath: 'assets/leaves/tomate_taches.jpg',
    simulatedCategory: 'leaf_spot',
    visualSigns: ['taches brunes', 'zones jaunies'],
  ),
  LeafSample(
    id: 'leaf_003',
    assetPath: 'assets/leaves/tomate_jaunie.jpg',
    simulatedCategory: 'yellowing',
    visualSigns: ['feuille jaunie', 'couleur irrégulière'],
  ),
];