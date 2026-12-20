# Partie IA : entraîner le classifieur

Le modèle livré (`assets/model/plantdoctor_mnv2.tflite`) a déjà été entraîné le 07/12/2026 (log : `train_log_2026-12-07.txt`, métriques : `metrics_run_2026-12-07.json`, courbes : `resultats_2026-12-07.png`). Vous n'avez **rien à refaire** pour que l'app fonctionne. Cette page explique comment le refaire (pour comprendre, ou pour le présenter).

## Pas de catégorie « autre » : ML Kit s'en charge

Le modèle a **3 sorties** : `saine`, `taches`, `jaunissement`. La question « est-ce une feuille ? » est traitée **avant** le modèle par **Google ML Kit Image Labeling** (`lib/services/mlkit_leaf_detector.dart`). C'est un modèle général de Google, **embarqué dans l'APK** (hors ligne, sans services Google Play), qui reconnaît environ 400 étiquettes. La photo est acceptée si une étiquette végétale (`Plant`, `Flower`, `Vegetable`, `Tree`…) dépasse 40 %. Sinon, l'app affiche « Ce n'est pas une feuille » et ce que ML Kit voit (par exemple « Pattern 71 %, Building 42 % »).

Une 4e sortie `autre`, entraînée sur des objets (Imagenette, Caltech-101), a été essayée puis **retirée** : elle doublait le contrôle de ML Kit, demandait 450 Mo de téléchargements en plus et prenait de la capacité au modèle. Tout le modèle sert maintenant à distinguer les 3 catégories du projet. L'app accepte toujours un modèle à 4 sorties (`autre` dans `labels.txt`) si on le réintroduit un jour.

> Tests sur émulateur : les 9 feuilles de la galerie sont acceptées et bien classées (8 en debug, la 9e — pommier sain — en release après abaissement du seuil) ; une scène virtuelle de caméra et un graphique sont refusés (debug et release). Le seuil est passé de 50 % à 40 % car une feuille de pommier saine sortait à « Plant 49 % ».

## Option A : Google Colab (recommandé)

1. Ouvrir https://colab.research.google.com → *Fichier > Importer un notebook* → `PlantDoctor_training_colab.ipynb`.
2. *Exécution > Modifier le type d'exécution* → **GPU T4**.
3. *Exécution > Tout exécuter*. Durée : ~15 min sur GPU (téléchargements compris).
4. La dernière cellule télécharge `plantdoctor_model.zip` (modèle + résultats des tests). Copier `plantdoctor_mnv2.tflite`, `labels.txt` et `metrics.json` dans `assets/model/`, puis `flutter run`.

## Option B : sur votre PC

```bash
pip install tensorflow pillow numpy
git clone --depth 1 --filter=blob:none --sparse https://github.com/spMohanty/PlantVillage-Dataset.git
cd PlantVillage-Dataset && git sparse-checkout set raw/color && cd ..
python ml/train_plantdoctor.py --data PlantVillage-Dataset/raw/color --out export
```

Sur CPU (4 cœurs) : ~45 min (15 000 images).

## Choix expliqués (à présenter à l'oral)

| Choix | Pourquoi |
|---|---|
| **3 catégories descriptives** au lieu des 38 maladies | Correspond au sujet (saine / taches / jaunissement) et évite de présenter l'app comme un outil de diagnostic. |
| Regroupement des classes (`CLASS_MAP`) | *healthy* → saine ; maladies à taches (septoriose, alternariose, tavelure, black rot, bactérioses…) → taches ; *Citrus greening*, *Tomato Yellow Leaf Curl Virus*, *Tomato mosaic virus*, *Spider mites* et *Leaf Mold* → jaunissement. Avec seulement les 2 premières, le modèle reconnaissait l'espèce (oranger, tomate enroulée) au lieu du jaune, et classait en « taches » les feuilles jaunies d'autres plantes. Les maladies ambiguës (mildiou, oïdium, rouille) restent **exclues**. |
| Vos photos (`--extra mes_photos`, sous-dossiers par catégorie) | Ajoutent de vraies photos de terrain ; toutes prises, répétées ×4 à l'entraînement (`--extra-repeat`), et une part va au test (`test_by_source_class["extra:…"]`). |
| **Équilibrage** : **même taille pour les 3 catégories**, 5 000 images chacune (saine, taches, jaunissement), réparties entre les sous-classes | Aucune catégorie ne domine. Jaunissement passe de 2 400 à 5 000 vraies images (5 maladies). Total : 15 000 images, qui tiennent dans la mémoire de Colab. Le test rapporte aussi l'**accuracy équilibrée** (moyenne des rappels). |
| **MobileNetV2** + transfer learning | Léger (4,5 Mo en float16), rapide sur téléphone, très bon point de départ pour de petites bases. |
| 2 phases : tête seule (lr 1e-3, 10 époques max) puis fine-tuning des **60** dernières couches (lr 2e-5, 12 époques max), BatchNorm gelées | Méthode classique qui évite de « casser » les poids ImageNet ; 60 couches au lieu de 30 pour mieux apprendre les détails (couleur, texture des taches). |
| **Astuces** : EarlyStopping (patience 3, retour aux meilleurs poids), ReduceLROnPlateau (×0,3), label smoothing 0,1 | Le modèle s'arrête au bon moment au lieu de sur-apprendre ; le taux d'apprentissage baisse quand la validation stagne ; le label smoothing rend le modèle moins « sûr de lui » à tort, utile pour les feuilles ambiguës (jaune + taches) et pour une confiance plus honnête. |
| Essai rapide avant l'entraînement (cellule 2 bis) | Détecte une erreur en 2 min au lieu d'attendre la fin de l'entraînement. |
| Augmentation (flip, rotation, zoom, décalage, luminosité, contraste ; **pas de teinte**) | Réduit le sur-apprentissage aux conditions de prise de vue de PlantVillage. |
| Normalisation **dans** le modèle | L'app Flutter envoie juste les pixels 0-255 : pas de risque d'erreur de prétraitement côté Dart. |
| Split 70/15/15 stratifié, images de la galerie **exclues** | Évaluation honnête, et la comparaison simulation/modèle dans l'app est valide. |

## Tests du modèle (étape 6 du notebook)

Après l'entraînement, le notebook vérifie la précision du modèle avec 7 tests. Les résultats sont dans `tests_report.json`, téléchargé avec le modèle.

| Test | Ce qu'il vérifie | Objectif |
|---|---|---|
| 6.1 Vérifications automatiques | accuracy, accuracy équilibrée, rappel et précision par catégorie, confusion jaunissement ↔ taches, accord TFLite / Keras, maladie la moins bien reconnue (test interne) | ≥ 90 %, ≥ 85 % par catégorie, confusion ≤ 5 %, accord ≥ 99 %, pire maladie ≥ 70 % |
| **6.2 Test indépendant PlantVillage** | **1 000 images par classe** (3 000 au total), mises de côté **avant** l'entraînement (`--holdout`), réparties entre toutes les maladies (au plus 15 % de chacune) ; mêmes vérifications + chaque maladie une par une | mêmes objectifs, chaque maladie ≥ 80 %, écart avec le test interne ≤ 3 pts |
| 6.3 Galerie de l'app | les 9 images de la galerie, exclues de l'entraînement | 9/9 |
| 6.4 Erreurs en images | les erreurs les plus sûres d'elles, et qui est confondu avec qui | à analyser |
| 6.5 Confiance | le seuil de 60 % de l'app sépare-t-il les bonnes et les mauvaises réponses ? | erreurs plus fréquentes sous 60 % |
| 6.6 Robustesse | 300 images abîmées : sombre, claire, floue, tournée, JPEG compressé, basse résolution, zoom, **lumière chaude** | perte ≤ 10 points |
| 6.7 Tes photos (optionnel) | un zip `mes_tests/<catégorie>/` de vraies photos, différentes de `mes_photos` | ≥ 70 % par catégorie |

**Deux tests sur PlantVillage, pourquoi ?** Le test interne (15 % des 15 000 images sélectionnées) vient de la même sélection que l'entraînement. Le test indépendant est tiré **avant** toute sélection, avec le même nombre d'images par classe et toutes les maladies représentées. Si les deux scores sont proches, le résultat est stable.

Les tests 6.1 à 6.6 utilisent des images PlantVillage (photos de labo) : seul le test 6.7 mesure le modèle sur de vraies photos de téléphone. PlantVillage contient parfois plusieurs photos d'une même feuille : même le test indépendant peut donc être un peu optimiste. Le test « lumière chaude » est important pour ce projet, car une lumière jaune peut faire passer une feuille saine pour une feuille jaunie.

## Résultats du modèle à 3 catégories (test, 1 080 images)

> Ces chiffres sont ceux du modèle du 07/12/2026 (ancienne version : jaunissement = 2 maladies, 2 400 images par catégorie). Après ré-entraînement, voir `assets/model/metrics.json` et l'écran « À propos du modèle » de l'app.

| Catégorie | Précision | Rappel | F1 |
|---|---|---|---|
| saine | 0,940 | 0,994 | 0,966 |
| taches | 0,988 | 0,936 | 0,962 |
| jaunissement | 0,994 | 0,989 | 0,992 |
| **Accuracy** | | | **0,973** |

Matrice de confusion (lignes = vrai, colonnes = prédit : saine, taches, jaunissement) :
```
saine         358    2    0
taches         21  337    2
jaunissement    2    2  356
```
L'erreur principale : des feuilles « taches » prédites « saines » (taches petites ou peu contrastées, surtout *Tomato Target Spot* : 70 %).

## Limites (à dire honnêtement à l'oral)

* **Biais de domaine** : PlantVillage = photos de labo, une feuille, fond uni. Les études montrent une forte chute de précision sur des photos de terrain. Nos 97 % ne valent que pour ce type d'images.
* **Monde fermé** : le modèle classe toujours dans une des 3 catégories. C'est ML Kit qui refuse les photos qui ne sont pas des plantes ; s'il accepte par erreur une photo (ex. « Plant 42 % » sur un mur vert), le modèle la classera quand même. Une feuille avec à la fois des taches et du jaunissement n'a qu'une seule réponse (voir les probabilités par catégorie dans l'app). Seuil d'alerte dans l'app : confiance < 60 %.
* PlantVillage contient plusieurs photos de la même feuille : le score de test est probablement un peu optimiste.
* Aucune validation agronomique : c'est une démonstration pédagogique.
