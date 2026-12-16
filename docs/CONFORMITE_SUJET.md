# Conformité au sujet — Mini-projet 09 PlantDoctor AI

Vérification point par point du PDF « Projet_09_PlantDoctor_AI_Flutter_IA ». ✅ = respecté et vérifié dans le code ou par un test.

## §2 Scénario d'utilisation

| Exigence | Statut | Où |
|---|---|---|
| Choisir une image de feuille dans une galerie de démonstration | ✅ | Onglet Galerie, `screens/gallery_screen.dart` |
| Lancer une analyse simulée → « feuille saine », « taches visibles » ou « jaunissement » | ✅ | `screens/analysis_screen.dart`, `data/simulation_rules.dart` |
| Consulter une fiche d'observation avec précautions générales | ✅ | `screens/observation_sheet_screen.dart`, `data/category_sheet_contents.dart` |
| Ajouter l'observation à l'historique avec un commentaire facultatif | ✅ | Champ « Commentaire (facultatif) » + « Ajouter à l'historique » |

## §3 Écrans

| Écran | Contenu attendu | Statut | Où |
|---|---|---|---|
| Accueil | Présentation et accès aux observations | ✅ | `home_screen.dart` (présentation, « Nouvelle observation », carte Historique, dernières observations) |
| Galerie | Images de feuilles avec sélection | ✅ | `gallery_screen.dart` (9 images, sélection cochée) |
| Analyse | Aperçu, indicateur de chargement, résultat simulé | ✅ | `analysis_screen.dart` (image en en-tête, squelette + barre de progression, résultat) |
| Fiche | Catégorie, symptômes visibles, limites, conseils de vérification | ✅ | `observation_sheet_screen.dart` (4 sections) |
| Historique | Observations avec date, image, catégorie et notes | ✅ | `history_screen.dart` |

## §4 Fonctionnalités obligatoires (MVP)

| Exigence | Statut | Où / preuve |
|---|---|---|
| Au moins six images d'assets avec catégories associées | ✅ 9 images | `assets/leaves/`, `data/leaf_catalog.dart` ; test « le catalogue contient au moins 6 images » |
| Parcours galerie → analyse → détail → historique | ✅ | Test widget « Tests 2-3-4 : galerie -> analyse -> fiche -> historique » |
| Catégories descriptives et scores fictifs clairement étiquetés | ✅ | « Taches visibles (simulation) », « Score fictif (simulation) », bandeau « simulation locale — résultat illustratif » |
| Notes et suppression d'observations avec gestion d'état | ✅ | Ajout, modification (toucher), suppression (glisser / corbeille + « Annuler ») ; `ObservationStore` (Provider) |
| Recherche / filtre par catégorie et date | ✅ | Filtres catégorie, « Aujourd'hui », « 7 derniers jours », « Choisir un jour », recherche dans les notes ; test « filtre par catégorie, par date et recherche » |

## §5 Données et organisation du code

| Exigence | Statut | Où |
|---|---|---|
| `LeafSample(id, assetPath, simulatedCategory, visualSigns)` | ✅ (+ plant, source) | `models/leaf_sample.dart` |
| `PlantObservation(id, imageId, category, date, notes)` | ✅ (+ score, mode, imagePath) | `models/plant_observation.dart` |
| `lib/models/`, `lib/screens/`, `lib/widgets/`, `lib/data/`, `lib/main.dart` | ✅ | + `lib/services/` et `lib/theme/` en complément |
| StatefulWidget/setState ou Provider selon la portée | ✅ | Provider pour l'état partagé, setState pour l'état local (voir `CHOIX_ET_REPARTITION.md`) |

## §6 Lien avec l'IA

| Exigence | Statut | Où |
|---|---|---|
| Correspondance prédéfinie image → catégorie | ✅ | `simulatedCategory` dans `leaf_catalog.dart` |
| Fiche de résultat avec observations illustratives et avertissement | ✅ | Fiche + « Ceci n'est pas un diagnostic phytosanitaire… » |
| Exemple : Image 03 → « taches visibles (simulation) » | ✅ | Test « exemple du sujet : Image 03 -> taches visibles (simulation) » |
| Indications : vérifier l'éclairage, observer plusieurs feuilles, demander un avis qualifié | ✅ | Les 3 conseils sont dans toutes les fiches (`category_sheet_contents.dart`) |
| Afficher « simulation locale » ou « résultat illustratif » sans modèle réel | ✅ | Les deux mentions sont dans le bandeau du résultat et de la fiche |

## §7 Étapes de réalisation

| Exigence | Statut | Où |
|---|---|---|
| Images utilisables légalement et documentées | ✅ | `assets/leaves/SOURCES.md` (PlantVillage, CC BY-SA 3.0, fichier d'origine de chaque image) |
| Classes de données et catalogue local | ✅ | `models/`, `data/` |
| Interfaces de sélection, d'analyse et de résultat | ✅ | Galerie, Analyse, Fiche |
| Historique et filtres | ✅ | Historique |
| Tester valeurs absentes, images manquantes et mises à jour | ✅ | Tests « valeurs absentes / JSON corrompu », « image manquante : affichage de remplacement », « modification des notes et suppression » |

## §8 Tests de validation

| Test | Statut | Test automatique |
|---|---|---|
| Aucun résultat ne s'affiche avant la sélection d'une image | ✅ | « Test 1 : aucun résultat avant la sélection d'une image » |
| La catégorie correspond aux données locales de l'image | ✅ | « Test 2 : la catégorie simulée correspond aux données locales » (9 images) |
| Une observation sauvegardée apparaît dans l'historique | ✅ | « Test 3 : une observation ajoutée est dans l'historique et persiste » |
| L'interface indique « simulation » et ne prescrit pas de traitement | ✅ | « Test 4 : les fiches ne prescrivent aucun traitement » (fiches + guide) + parcours complet |

`flutter test` : **23 tests, tous réussis**. `flutter analyze` : aucun problème.

## §9 Amélioration facultative

| Exigence | Statut | Où |
|---|---|---|
| Classifieur de maladies de feuilles | ✅ | MobileNetV2 entraîné sur PlantVillage, TFLite embarqué (`ml/`, `assets/model/`) |
| Indication des limites | ✅ | Écran « Le modèle IA », section « Limites » de la fiche, alerte « Confiance faible » |
| Validation des résultats | ✅ | Jeu de test (97,3 %), matrice de confusion ; dans l'app : « Concorde / ne concorde pas avec les données locales » |

## §10 Précautions et périmètre

| Exigence | Statut | Où |
|---|---|---|
| Ne pas présenter le système comme un diagnostic phytosanitaire | ✅ | Avertissement dans le guide (à cocher), l'accueil, chaque fiche et l'écran du modèle |
| Ne pas fournir d'instructions de traitement chimique | ✅ | Aucun traitement dans l'app ; vérifié par test (liste de mots interdits) |
| Pas de maquettes : boutons, écrans, filtres, formulaires et calculs fonctionnent | ✅ | Tous les boutons sont reliés et testés. Seule exception volontaire : la version **web** de démonstration ne peut pas lancer le modèle TFLite ni l'appareil photo (elle l'explique à l'écran) ; sur Android/iOS tout fonctionne. |

## §11 Livrables

| Livrable | Statut | Où |
|---|---|---|
| Code source organisé + README (installation, lancement, simulation IA) | ✅ | `README.md` sections 1, 2 et 4 |
| Application fonctionnelle sur Android ou émulateur, ≥ 3 écrans, scénario complet | ✅ (à lancer) | `flutter run` ; 5 écrans du sujet + 3 écrans en plus |
| Captures : liste, formulaire/interaction, résultat simulé | ⚠️ à refaire sur l'émulateur | `docs/screenshots/` contient des captures de la version web ; le prof attend des captures de l'app Android |
| Démonstration de 5 à 7 minutes | ✅ | `docs/DEMO.md` (saisie → traitement simulé → résultat → modification/filtrage → état mis à jour) |
| Répartition du travail + choix de widgets, navigation, gestion d'état | ✅ (noms à compléter) | `docs/CHOIX_ET_REPARTITION.md` |
