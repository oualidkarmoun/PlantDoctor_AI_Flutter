import '../models/leaf_sample.dart';

/// Les 3 catégories DESCRIPTIVES du projet (ce ne sont pas des diagnostics).
const String saine = 'Feuille saine';
const String taches = 'Taches visibles';
const String jaunissement = 'Jaunissement';
const List<String> categories = [saine, taches, jaunissement];

/// JEU D'ESSAI : 9 images de feuilles avec leur catégorie prédéfinie.
///
/// Images : PlantVillage Dataset (Hughes & Salathé, 2015), licence CC BY-SA 3.0.
/// Le détail de chaque image est dans assets/leaves/SOURCES.md.
const List<LeafSample> leafCatalog = [
  LeafSample(
    id: 'leaf_01',
    assetPath: 'assets/leaves/leaf_01.jpg',
    simulatedCategory: saine,
    visualSigns: [
      "Limbe vert uniforme",
      "Nervures bien visibles",
      "Aucune tache apparente",
    ],
  ),
  LeafSample(
    id: 'leaf_02',
    assetPath: 'assets/leaves/leaf_02.jpg',
    simulatedCategory: jaunissement,
    visualSigns: [
      "Marbrures jaunes asymétriques",
      "Zones vert pâle entre les nervures",
      "Contraste jaune / vert irrégulier",
    ],
  ),
  LeafSample(
    id: 'leaf_03',
    assetPath: 'assets/leaves/leaf_03.jpg',
    simulatedCategory: taches,
    visualSigns: [
      "Nombreuses petites taches claires à bord sombre",
      "Taches réparties sur tout le limbe",
      "Léger jaunissement autour des taches",
    ],
  ),
  LeafSample(
    id: 'leaf_04',
    assetPath: 'assets/leaves/leaf_04.jpg',
    simulatedCategory: saine,
    visualSigns: [
      "Feuille vert foncé homogène",
      "Bords réguliers",
      "Surface sans lésion visible",
    ],
  ),
  LeafSample(
    id: 'leaf_05',
    assetPath: 'assets/leaves/leaf_05.jpg',
    simulatedCategory: jaunissement,
    visualSigns: [
      "Limbe jaune-vert pâle",
      "Bords enroulés vers le haut",
      "Feuille de petite taille / déformée",
    ],
  ),
  LeafSample(
    id: 'leaf_06',
    assetPath: 'assets/leaves/leaf_06.jpg',
    simulatedCategory: taches,
    visualSigns: [
      "Taches brunes arrondies",
      "Contour plus sombre autour des taches",
      "Taches dispersées sur le limbe",
    ],
  ),
  LeafSample(
    id: 'leaf_07',
    assetPath: 'assets/leaves/leaf_07.jpg',
    simulatedCategory: saine,
    visualSigns: [
      "Couleur verte uniforme",
      "Surface lisse et brillante",
      "Aucune décoloration",
    ],
  ),
  LeafSample(
    id: 'leaf_08',
    assetPath: 'assets/leaves/leaf_08.jpg',
    simulatedCategory: taches,
    visualSigns: [
      "Taches brunes avec anneaux concentriques",
      "Halo jaune autour de certaines taches",
      "Lésions plus nombreuses près du bord",
    ],
  ),
  LeafSample(
    id: 'leaf_09',
    assetPath: 'assets/leaves/leaf_09.jpg',
    simulatedCategory: jaunissement,
    visualSigns: [
      "Jaunissement marqué du bord des folioles",
      "Folioles enroulées et froissées",
      "Nervures restées vertes",
    ],
  ),
];

/// Retrouve une image du jeu d'essai (null si l'id est inconnu).
LeafSample? findLeaf(String id) {
  for (final leaf in leafCatalog) {
    if (leaf.id == id) return leaf;
  }
  return null;
}

/// RÈGLE DE LA SIMULATION LOCALE : image -> catégorie prédéfinie.
/// Aucun vrai modèle d'IA n'est utilisé (exemple du sujet :
/// Image 03 -> « taches visibles (simulation) »).
String simulateAnalysis(LeafSample leaf) => leaf.simulatedCategory;

/// Libellé d'un résultat, clairement marqué comme simulé.
String simulatedLabel(String category) => '$category (simulation)';

/// Score FICTIF entre 0.70 et 0.95, toujours le même pour une image donnée.
/// Il sert seulement à illustrer l'interface : à afficher comme « fictif ».
double fictiveScore(String id) {
  var hash = 0;
  for (final unit in id.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return 0.70 + (hash % 26) / 100;
}
