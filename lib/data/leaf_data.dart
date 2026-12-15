
import '../models/leaf_sample.dart';

const List<LeafSample> leafSamples = [
  // Feuilles saines
  LeafSample(
    id: 'leaf_001',
    assetPath: 'assets/leaves/healthy/healthy_01.jpg',
    simulatedCategory: 'healthy',
    visualSigns: ['couleur uniforme', 'pas de taches visibles'],
  ),
  LeafSample(
    id: 'leaf_002',
    assetPath: 'assets/leaves/healthy/healthy_02.jpg',
    simulatedCategory: 'healthy',
    visualSigns: ['feuille verte', 'aspect sain'],
  ),
  LeafSample(
    id: 'leaf_003',
    assetPath: 'assets/leaves/healthy/healthy_03.jpg',
    simulatedCategory: 'healthy',
    visualSigns: ['couleur verte', 'surface régulière'],
  ),
  LeafSample(
    id: 'leaf_004',
    assetPath: 'assets/leaves/healthy/healthy_04.jpg',
    simulatedCategory: 'healthy',
    visualSigns: ['feuille saine', 'absence de taches visibles'],
  ),

  // Feuilles avec des taches
  LeafSample(
    id: 'leaf_005',
    assetPath: 'assets/leaves/spots/spots_01.jpg',
    simulatedCategory: 'leaf_spot',
    visualSigns: ['taches visibles', 'zones brunes'],
  ),
  LeafSample(
    id: 'leaf_006',
    assetPath: 'assets/leaves/spots/spots_02.jpg',
    simulatedCategory: 'leaf_spot',
    visualSigns: ['taches brunes', 'décoloration locale'],
  ),
  LeafSample(
    id: 'leaf_007',
    assetPath: 'assets/leaves/spots/spots_03.jpg',
    simulatedCategory: 'leaf_spot',
    visualSigns: ['présence de taches', 'zones irrégulières'],
  ),
  LeafSample(
    id: 'leaf_008',
    assetPath: 'assets/leaves/spots/spots_04.jpg',
    simulatedCategory: 'leaf_spot',
    visualSigns: ['taches sur la feuille', 'couleur irrégulière'],
  ),

  // Feuilles jaunies
  LeafSample(
    id: 'leaf_009',
    assetPath: 'assets/leaves/yellowing/yellowing_01.jpg',
    simulatedCategory: 'yellowing',
    visualSigns: ['feuille jaunie', 'perte de couleur verte'],
  ),
  LeafSample(
    id: 'leaf_010',
    assetPath: 'assets/leaves/yellowing/yellowing_02.jpg',
    simulatedCategory: 'yellowing',
    visualSigns: ['zones jaunes', 'couleur irrégulière'],
  ),
  LeafSample(
    id: 'leaf_011',
    assetPath: 'assets/leaves/yellowing/yellowing_03.jpg',
    simulatedCategory: 'yellowing',
    visualSigns: ['jaunissement visible', 'décoloration'],
  ),
  LeafSample(
    id: 'leaf_012',
    assetPath: 'assets/leaves/yellowing/yellowing_04.jpg',
    simulatedCategory: 'yellowing',
    visualSigns: ['feuille jaunie', 'zones décolorées'],
  ),
];
