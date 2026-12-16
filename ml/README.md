# Partie IA : entraîner le classifieur

Le modèle livré (`assets/model/leaf_classifier_mobilenetv2.tflite`) a déjà été entraîné le 07/12/2026 (log : `train_log_2026-12-07.txt`, métriques : `metrics_run_2026-12-07.json`, courbes : `resultats_2026-12-07.png`). Vous n'avez **rien à refaire** pour que l'app fonctionne. Cette page explique comment le refaire (pour comprendre, ou pour le présenter).

## Option A : Google Colab (recommandé)

1. Ouvrir https://colab.research.google.com → *Fichier > Importer un notebook* → `PlantDoctor_training_colab.ipynb`.
2. *Exécution > Modifier le type d'exécution* → **GPU T4**.
3. *Exécution > Tout exécuter*. Durée : ~5 min sur GPU (téléchargement ~700 Mo compris).
4. La dernière cellule télécharge `plantdoctor_model.zip`. Copier `leaf_classifier_mobilenetv2.tflite`, `class_labels.txt` et `model_metrics.json` dans `assets/model/`, puis `flutter run`.

## Option B : sur votre PC

```bash
pip install tensorflow pillow numpy
git clone --depth 1 --filter=blob:none --sparse https://github.com/spMohanty/PlantVillage-Dataset.git
cd PlantVillage-Dataset && git sparse-checkout set raw/color && cd ..
python ml/train_plantdoctor.py --data PlantVillage-Dataset/raw/color --out export
```

Sur CPU (4 cœurs) : ~10 min.

## Choix expliqués (à présenter à l'oral)

| Choix | Pourquoi |
|---|---|
| **3 catégories descriptives** au lieu des 38 maladies | Correspond au sujet (saine / taches / jaunissement) et évite de présenter l'app comme un outil de diagnostic. |
| Regroupement des classes (`CLASS_MAP`) | *healthy* → saine ; maladies à taches (septoriose, alternariose, tavelure, black rot, bactérioses…) → taches ; *Citrus greening* et *Tomato Yellow Leaf Curl Virus* → jaunissement. Les maladies ambiguës (mildiou, oïdium, rouille, mosaïque, acariens) sont **exclues** pour ne pas mélanger les catégories. |
| **Équilibrage** 2 400 images / catégorie, réparties entre les sous-classes | Sinon « jaunissement » (2 classes énormes) ou « saine » dominerait. |
| **MobileNetV2** + transfer learning | Léger (4,5 Mo en float16), rapide sur téléphone, très bon point de départ pour de petites bases. |
| 2 phases : tête seule (lr 1e-3) puis fine-tuning des 30 dernières couches (lr 1e-5), BatchNorm gelées | Méthode classique qui évite de « casser » les poids ImageNet. |
| Augmentation (flip, rotation, zoom, luminosité, contraste) | Réduit le sur-apprentissage aux conditions de prise de vue de PlantVillage. |
| Normalisation **dans** le modèle | L'app Flutter envoie juste les pixels 0-255 : pas de risque d'erreur de prétraitement côté Dart. |
| Split 70/15/15 stratifié, images de la galerie **exclues** | Évaluation honnête, et la comparaison simulation/modèle dans l'app est valide. |

## Résultats (test, 1 080 images)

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
* **Monde fermé** : toute image (même un chat) sera classée dans une des 3 catégories. Seuil d'alerte dans l'app : confiance < 60 %.
* PlantVillage contient plusieurs photos de la même feuille : le score de test est probablement un peu optimiste.
* Aucune validation agronomique : c'est une démonstration pédagogique.
