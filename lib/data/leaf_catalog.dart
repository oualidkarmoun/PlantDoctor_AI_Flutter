import '../models/leaf_category.dart';
import '../models/leaf_sample.dart';

/// Jeu d'essai local : 9 images de feuilles + catégorie descriptive associée.
///
/// Provenance : PlantVillage Dataset (Hughes & Salathé, 2015),
/// https://github.com/spMohanty/PlantVillage-Dataset — licence CC BY-SA 3.0.
/// Ces 9 images ont été EXCLUES de l'entraînement du modèle TFLite, pour que
/// la comparaison simulation / modèle dans l'app soit honnête.
/// Le détail est dans assets/leaves/SOURCES.md.
const List<LeafSample> leafCatalog = [
  LeafSample(
    id: 'leaf_01',
    assetPath: 'assets/leaves/leaf_01_saine.jpg',
    simulatedCategory: LeafCategory.saine,
    plant: 'Tomate',
    visualSigns: [
      "Limbe vert uniforme",
      "Nervures bien visibles",
      "Aucune tache apparente",
    ],
    sourceClass: "Tomato___healthy",
    sourceFile: "67fb6b30-9542-4606-9438-da3e96b6a2d7___GH_HL Leaf 213.2.JPG",
  ),
  LeafSample(
    id: 'leaf_02',
    assetPath: 'assets/leaves/leaf_02_jaunissement.jpg',
    simulatedCategory: LeafCategory.jaunissement,
    plant: 'Oranger',
    visualSigns: [
      "Marbrures jaunes asymétriques",
      "Zones vert pâle entre les nervures",
      "Contraste jaune / vert irrégulier",
    ],
    sourceClass: "Orange___Haunglongbing_(Citrus_greening)",
    sourceFile: "3af2ebf6-bc4d-45e5-a90a-561e8ab3e0bc___CREC_HLB 5713.JPG",
  ),
  LeafSample(
    id: 'leaf_03',
    assetPath: 'assets/leaves/leaf_03_taches.jpg',
    simulatedCategory: LeafCategory.taches,
    plant: 'Tomate',
    visualSigns: [
      "Nombreuses petites taches claires à bord sombre",
      "Taches réparties sur tout le limbe",
      "Léger jaunissement autour des taches",
    ],
    sourceClass: "Tomato___Septoria_leaf_spot",
    sourceFile: "7c92fec0-46dd-4130-bf41-b054e974edff___Keller.St_CG 2007.JPG",
  ),
  LeafSample(
    id: 'leaf_04',
    assetPath: 'assets/leaves/leaf_04_saine.jpg',
    simulatedCategory: LeafCategory.saine,
    plant: 'Pommier',
    visualSigns: [
      "Feuille vert foncé homogène",
      "Bords réguliers",
      "Surface sans lésion visible",
    ],
    sourceClass: "Apple___healthy",
    sourceFile: "ce9a3738-55ea-4974-8539-922ed4f864b8___RS_HL 6175.JPG",
  ),
  LeafSample(
    id: 'leaf_05',
    assetPath: 'assets/leaves/leaf_05_jaunissement.jpg',
    simulatedCategory: LeafCategory.jaunissement,
    plant: 'Tomate',
    visualSigns: [
      "Limbe jaune-vert pâle",
      "Bords enroulés vers le haut",
      "Feuille de petite taille / déformée",
    ],
    sourceClass: "Tomato___Tomato_Yellow_Leaf_Curl_Virus",
    sourceFile:
        "12a87d9e-367c-491c-a7bf-534dd723678b___UF.GRC_YLCV_Lab 01447.JPG",
  ),
  LeafSample(
    id: 'leaf_06',
    assetPath: 'assets/leaves/leaf_06_taches.jpg',
    simulatedCategory: LeafCategory.taches,
    plant: 'Vigne',
    visualSigns: [
      "Taches brunes arrondies",
      "Contour plus sombre autour des taches",
      "Taches dispersées sur le limbe",
    ],
    sourceClass: "Grape___Black_rot",
    sourceFile: "204c54ed-d895-4fb5-a2ba-4164ea1b19d3___FAM_B.Rot 3163.JPG",
  ),
  LeafSample(
    id: 'leaf_07',
    assetPath: 'assets/leaves/leaf_07_saine.jpg',
    simulatedCategory: LeafCategory.saine,
    plant: 'Poivron',
    visualSigns: [
      "Couleur verte uniforme",
      "Surface lisse et brillante",
      "Aucune décoloration",
    ],
    sourceClass: "Pepper,_bell___healthy",
    sourceFile: "c0466e8b-d9cd-4bad-83c0-e8813b17788c___JR_HL 8053.JPG",
  ),
  LeafSample(
    id: 'leaf_08',
    assetPath: 'assets/leaves/leaf_08_taches.jpg',
    simulatedCategory: LeafCategory.taches,
    plant: 'Pomme de terre',
    visualSigns: [
      "Taches brunes avec anneaux concentriques",
      "Halo jaune autour de certaines taches",
      "Lésions plus nombreuses près du bord",
    ],
    sourceClass: "Potato___Early_blight",
    sourceFile: "1a38f06b-da2a-4c57-bef1-a73254896403___RS_Early.B 9178.JPG",
  ),
  LeafSample(
    id: 'leaf_09',
    assetPath: 'assets/leaves/leaf_09_jaunissement.jpg',
    simulatedCategory: LeafCategory.jaunissement,
    plant: 'Tomate',
    visualSigns: [
      "Jaunissement marqué du bord des folioles",
      "Folioles enroulées et froissées",
      "Nervures restées vertes",
    ],
    sourceClass: "Tomato___Tomato_Yellow_Leaf_Curl_Virus",
    sourceFile: "8c3d74c6-4523-455e-8be9-06a613d416b4___YLCV_NREC 2264.JPG",
  ),
];

/// Recherche d'une image du catalogue (null si l'id est inconnu).
LeafSample? findSample(String id) {
  for (final s in leafCatalog) {
    if (s.id == id) return s;
  }
  return null;
}
