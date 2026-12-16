# Script de démonstration (6 à 7 min)

Préparation : app lancée sur l'émulateur ou le téléphone, **historique vide** (supprimer les observations ou réinstaller), mode **Simulation**. Garder `ml/resultats_2026-12-07.png` ouvert sur le PC.

Le parcours demandé par le sujet (§11) : **saisie → traitement simulé → résultat → modification/filtrage → état mis à jour**.

| Temps | Écran | Action | Ce qu'on dit |
|---|---|---|---|
| 0:00 – 0:40 | Lancement + guide | Montrer l'écran de lancement, puis faire défiler 2 pages du guide. Toucher « Passer » puis « Commencer ». | « Au démarrage, un guide explique comment utiliser l'app. La dernière page rappelle que ce n'est **pas un diagnostic** et que l'app ne donne **aucun traitement**. » |
| 0:40 – 1:10 | Accueil | Montrer le bandeau « simulation locale », le choix du mode, la barre de navigation en bas. | « 4 onglets : Accueil, Galerie, Historique, Statistiques. Deux modes : la simulation demandée par le sujet, et un vrai modèle IA que nous avons entraîné. » |
| 1:10 – 1:50 | Galerie | Montrer que « Analyser l'image » est grisé. Filtrer « Tomate ». Toucher l'**Image 03**. | « 9 images libres de droits (PlantVillage, CC BY-SA). Sans image sélectionnée, pas d'analyse possible : c'est le test n°1. La sélection est un état local (`setState`). » |
| 1:50 – 2:40 | Analyse (simulation) | « Analyser l'image » → « Lancer l'analyse » → chargement → résultat. | « **Saisie → traitement simulé → résultat.** Image 03 donne « Taches visibles (simulation) », comme dans les données locales. La jauge affiche un score **fictif**, et c'est écrit. » |
| 2:40 – 3:30 | Fiche | « Voir la fiche ». Défiler : symptômes, limites, conseils (éclairage, plusieurs feuilles, avis qualifié). Écrire la note « feuille du bas, plant 2 ». « Ajouter à l'historique ». | « La fiche décrit et donne des conseils de vérification, jamais de traitement. » |
| 3:30 – 4:00 | Historique | L'app ouvre l'onglet Historique : l'observation est là, sous « Aujourd'hui ». Faire 2 autres observations rapides (Image 01, Image 05). | « L'historique est partagé via **Provider** et sauvegardé sur le téléphone : il survit au redémarrage. » |
| 4:00 – 4:45 | Historique | **Filtre** « Taches visibles », filtre « Aujourd'hui », recherche dans les notes. Toucher une observation → **modifier la note**. Glisser pour **supprimer** → « Annuler ». Onglet Statistiques. | « **Modification / filtrage → état mis à jour** : chaque action met à jour la liste, le compteur de l'onglet et les statistiques. » |
| 4:45 – 5:45 | Analyse (modèle) | Galerie → Image 08 → mode « Modèle IA » → Lancer. Montrer les 3 probabilités, le temps d'inférence, « Concorde avec les données locales ». | « Partie IA : MobileNetV2 en transfer learning sur PlantVillage, regroupé en nos 3 catégories, exporté en TFLite de 4,5 Mo, exécuté **hors ligne sur le téléphone**. Ces 9 images n'ont pas servi à l'entraînement. » |
| 5:45 – 6:30 | Le modèle IA | Accueil → carte « Le modèle IA » : 97,3 %, matrice de confusion, limites. | « 97 % sur le test, mais sur des photos de labo à fond uni. Sur le terrain la précision chuterait. C'est pour ça qu'on dit "expérimental". » |
| 6:30 – 7:00 | Conclusion | (Option) « Analyser ma photo » avec l'appareil photo. | « Choix : Provider pour l'état partagé, setState pour l'état local, barre de navigation + `Navigator.push` pour le parcours, interface `LeafClassifier` pour tester sans le modèle. 23 tests automatiques. » |

## Questions probables du prof

* **Pourquoi Provider et pas setState partout ?** L'historique est lu par l'accueil, la fiche, l'historique, les statistiques et le badge de la barre du bas : c'est un état partagé. La sélection, le chargement et les filtres ne concernent qu'un écran : setState.
* **D'où vient le score en simulation ?** D'un calcul fixe à partir de l'identifiant de l'image : stable et marqué « fictif ».
* **Comment avez-vous validé le modèle ?** Split 70/15/15 stratifié, métriques par classe, matrice de confusion, 9 images tenues à l'écart, vérification que le TFLite donne la même réponse que Keras (200/200).
* **Pourquoi 3 catégories et pas 38 maladies ?** Le sujet demande des catégories descriptives et interdit de présenter l'app comme un diagnostic.
