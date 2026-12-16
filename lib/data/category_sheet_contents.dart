import '../models/leaf_category.dart';

/// Contenu de la fiche d'observation pour chaque catégorie.
/// Volontairement descriptif : AUCUN traitement (chimique ou autre) n'est
/// prescrit, conformément au périmètre du projet.
class CategorySheet {
  final String summary;
  final List<String> visibleSymptoms;
  final List<String> limits;
  final List<String> verificationTips;

  const CategorySheet({
    required this.summary,
    required this.visibleSymptoms,
    required this.limits,
    required this.verificationTips,
  });
}

const List<String> _commonTips = [
  "Vérifier l'éclairage de la photo (lumière naturelle, sans reflet ni ombre).",
  'Observer plusieurs feuilles de la même plante, pas une seule.',
  "Demander l'avis d'une personne qualifiée (technicien agricole, agronome) avant toute décision agricole.",
];

const List<String> _commonLimits = [
  "Ce résultat n'est pas un diagnostic phytosanitaire.",
  "Une même apparence peut avoir plusieurs causes (maladie, carence, stress hydrique, insectes, vieillissement).",
];

const Map<LeafCategory, CategorySheet> categorySheets = {
  LeafCategory.saine: CategorySheet(
    summary: "Aucune anomalie visible n'a été repérée sur cette image.",
    visibleSymptoms: [
      'Couleur verte homogène.',
      'Pas de tache, de trou ni de décoloration marquée.',
      'Forme de la feuille régulière.',
    ],
    limits: [
      ..._commonLimits,
      "Certains problèmes débutants ne se voient pas encore à l'œil nu.",
    ],
    verificationTips: [
      ..._commonTips,
      'Regarder aussi le dessous des feuilles et les tiges.',
    ],
  ),
  LeafCategory.taches: CategorySheet(
    summary: 'Des taches ou lésions sont visibles sur le limbe.',
    visibleSymptoms: [
      'Taches brunes, noires ou claires, parfois entourées d’un halo.',
      'Taches isolées ou regroupées, de taille variable.',
      'Parfois des anneaux concentriques ou un bord plus foncé.',
    ],
    limits: [
      ..._commonLimits,
      'Des dépôts (terre, eau, poussière) peuvent ressembler à des taches sur une photo.',
    ],
    verificationTips: [
      ..._commonTips,
      'Noter si les taches touchent surtout les feuilles basses ou hautes.',
      "Prendre une photo de près et une de loin pour suivre l'évolution.",
    ],
  ),
  LeafCategory.jaunissement: CategorySheet(
    summary:
        'La feuille présente une décoloration jaune (totale ou partielle).',
    visibleSymptoms: [
      'Zones jaunes ou vert pâle, uniformes ou en marbrures.',
      'Jaunissement entre les nervures ou sur les bords.',
      'Parfois feuille enroulée ou déformée.',
    ],
    limits: [
      ..._commonLimits,
      "La balance des blancs de l'appareil photo peut exagérer ou masquer le jaune.",
      'Le jaunissement des vieilles feuilles est souvent naturel.',
    ],
    verificationTips: [
      ..._commonTips,
      'Comparer avec les feuilles jeunes du haut de la plante.',
      "Noter les conditions récentes (arrosage, chaleur, froid).",
    ],
  ),
};
