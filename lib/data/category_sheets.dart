import '../models/leaf_category.dart';

/// Contenu de la fiche d'observation pour chaque catégorie.
/// Volontairement descriptif : AUCUN traitement (chimique ou autre) n'est
/// prescrit, conformément au périmètre du projet.
class CategorySheet {
  final String summary;
  final List<String> visibleSymptoms;
  final List<String> limits;
  final List<String> recommendations;

  const CategorySheet({
    required this.summary,
    required this.visibleSymptoms,
    required this.limits,
    required this.recommendations,
  });
}

const List<String> _commonLimits = [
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
    recommendations: [
      'Poursuivez votre programme habituel d’irrigation et de fertilisation.',
      'Maintenez une surveillance régulière de la parcelle, notamment après des épisodes humides ou chauds.',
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
    recommendations: [
      'Origine possible : maladie fongique, bactérienne ou brûlure solaire.',
      "Retirez les feuilles très atteintes si possible et évitez d'arroser le feuillage en fin de journée.",
      'Faites confirmer la cause par un agronome avant de choisir un traitement.',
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
    recommendations: [
      'Vérifiez l’humidité du sol, le drainage et la présence de ravageurs (pucerons, acariens).',
      'Observez la zone atteinte : feuilles anciennes (souvent azote ou magnésium) ou jeunes pousses (souvent fer).',
      'Faites valider le diagnostic par un technicien agricole avant tout apport d’engrais.',
    ],
  ),
};
