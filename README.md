# PlantDoctor AI 🌿

Mini-projet 09 — Développement mobile multiplateforme (ENIAD Berkane, filière IA, 2026-2027).

Application Flutter qui présente un parcours d'**observation** de feuilles :
galerie → analyse → fiche → historique. Deux modes d'analyse :

| Mode | Ce qui se passe | Étiquette affichée |
|---|---|---|
| **Simulation locale** (MVP demandé) | Table prédéfinie *image → catégorie* (`lib/data/leaf_catalog.dart`). Score **fictif** et stable. Aucun calcul d'IA. | « simulation locale — résultat illustratif » |
| **Modèle TFLite** (amélioration facultative §9) | MobileNetV2 entraîné par nous sur PlantVillage, exécuté **sur le téléphone, hors ligne**. Probabilités réelles, comparaison avec les données locales, alerte si la confiance est faible. | « modèle IA expérimental — non validé agronomiquement » |

> ⚠️ Ce n'est **pas** un diagnostic phytosanitaire. L'application ne prescrit **aucun traitement**.

---

## Fonctionnalités en plus du MVP (toujours dans le cadre du sujet)

| Fonctionnalité | Où |
|---|---|
| **Interface mobile** : barre de navigation en bas (4 onglets), charte graphique (vert forêt, police Poppins), écran de démarrage animé, icône d'application, vibrations (retour haptique), chargement « squelette », jauge de score animée | `theme/app_theme.dart`, `screens/app_shell.dart`, `screens/splash_screen.dart`, `widgets/` |
| Galerie filtrable par plante, historique « tirer pour rafraîchir », états vides illustrés | `screens/gallery_screen.dart`, `screens/history_screen.dart`, `widgets/empty_state.dart` |
| **Guide d’utilisation** à chaque démarrage (5 étapes + avertissement à accepter, bouton « Passer »), qu’on peut revoir avec le bouton « ? » de l’accueil | `screens/onboarding_screen.dart` |
| Mode sombre (bouton sur l'accueil, mémorisé) | `services/app_preferences.dart` |
| Statistiques : répartition par catégorie, activité sur 7 jours, accord modèle / données locales | `screens/stats_screen.dart`, `data/history_stats.dart` |
| Historique groupé par jour (Aujourd'hui, Hier, date) | `screens/history_screen.dart` |
| Export de l'historique filtré en CSV (copié dans le presse-papiers) | `data/history_stats.dart` |
| Photo personnelle (appareil photo / téléphone) analysée par le modèle réel | `screens/gallery_screen.dart` |
| Animations : transition de l'image (Hero), barres de score animées, apparition du résultat | widgets et écrans |
| Version web de démonstration (simulation seulement) dans un cadre de téléphone | `main.dart` (`_PhoneFrame`) |

## 1. Installation

Prérequis : **Flutter 3.47.x** (3.47.0 ou plus récent dans la 3.47, canal stable, Dart 3.13), Android Studio + un émulateur Android ou un téléphone en mode développeur.

> **Toute l'équipe utilise la même version de Flutter (3.47.x).** Elle est
> imposée dans `pubspec.yaml` : avec une autre version, `flutter pub get`
> s'arrête avec le message *« requires Flutter SDK version >=3.47.0 <3.48.0 »*.
> Sans cette règle, `pubspec.lock` serait regénéré différemment sur chaque PC.
>
> Changer de version (dans le dossier où Flutter est installé) :
>
> ```bash
> flutter --version            # voir la version actuelle
> git -C <dossier_flutter> fetch --tags
> git -C <dossier_flutter> checkout 3.47.0   # ou une autre 3.47.x
> flutter --version            # doit afficher 3.47.x
> ```

```bash
cd plant_doctor_ai
flutter pub get
flutter doctor          # vérifier qu'un appareil Android est disponible
```

## 2. Lancement

```bash
flutter devices                # repérer l'émulateur / le téléphone
flutter run                    # lance l'app en mode debug
flutter build apk --release    # APK installable : build/app/outputs/flutter-apk/app-release.apk
```

> Le mode « Modèle TFLite » utilise `tflite_flutter` (code natif) : il fonctionne sur **Android et iOS**, pas sur le web ni dans `flutter test`.

## 3. Tests

```bash
flutter analyze   # aucun problème
flutter test      # 23 tests
```

| Test du sujet (§8) | Où |
|---|---|
| Aucun résultat avant la sélection d'une image | `test/widget_flow_test.dart` → « Test 1 » (bouton désactivé, écran d'analyse vide) |
| La catégorie correspond aux données locales | `test/simulation_test.dart` (les 9 images) + parcours complet dans `widget_flow_test.dart` |
| Une observation sauvegardée apparaît dans l'historique | `test/observation_store_test.dart` (avec rechargement) + parcours complet |
| L'interface indique « simulation » et ne prescrit pas de traitement | `simulation_test.dart` (mots interdits dans les fiches) + parcours complet |
| Valeurs absentes, images manquantes, mises à jour (§7.5) | JSON corrompu / champs manquants, image absente → « Image introuvable », modification et suppression de notes |

## 4. Fonctionnement de la simulation IA

1. **Entrée** : l'image choisie dans la galerie (`LeafSample`).
2. **Simulation** (`lib/data/simulation_rules.dart`) : la catégorie est lue dans les données locales (`simulatedCategory`). Le score est **fictif** : calculé à partir de l'identifiant de l'image (toujours le même, entre 70 % et 95 %), juste pour illustrer l'interface d'un vrai classifieur.
3. Un indicateur de chargement s'affiche ~1 s pour reproduire l'expérience d'une analyse.
4. **Sortie** : la fiche (`lib/data/category_sheets.dart`) avec symptômes visibles, limites et conseils de vérification, sans aucun traitement.

Exemple demandé par le sujet : **Image 03 → « Taches visibles (simulation) »** ; conseils : vérifier l'éclairage, observer plusieurs feuilles, demander un avis qualifié.

## 5. Le modèle IA réel (bonus)

* **Données** : PlantVillage (Hughes & Salathé 2015, CC BY-SA 3.0). Les 26 classes utiles sont regroupées en 3 catégories descriptives (`saine`, `taches`, `jaunissement`), 2 400 images par catégorie (équilibré).
* **Modèle** : MobileNetV2 pré-entraîné ImageNet, tête dense entraînée 6 époques puis fine-tuning des 30 dernières couches pendant 3 époques. Augmentation : flips, rotations, zoom, luminosité, contraste.
* **Résultats (jeu de test, 1 080 images jamais vues)** : **accuracy 97,3 %**. F1 : saine 0,966, taches 0,962, jaunissement 0,992. Les 9 images de la galerie, exclues de l'entraînement, sont toutes bien classées.
* **Export** : `assets/model/plantdoctor_mnv2.tflite` (float16, 4,5 Mo). Entrée `[1,224,224,3]` pixels 0-255 (normalisation intégrée au modèle), sortie `[1,3]` probabilités.
* **Limites** (affichées dans l'app, écran « Le modèle IA ») : photos de laboratoire sur fond uni, donc forte baisse attendue sur des photos de terrain. Seulement 3 catégories. Confiance non calibrée. Pas de validation agronomique. La classe la plus difficile est *Tomato Target Spot* (70 %), souvent confondue avec « saine ».

Ré-entraîner : `ml/PlantDoctor_training_colab.ipynb` (Google Colab, GPU, ~5 min) ou `python ml/train_plantdoctor.py --data <PlantVillage>/raw/color --out export`. Détails dans `ml/README.md`.

## 6. Organisation du code

```
lib/
├── main.dart                       # démarrage, MultiProvider, thèmes
├── models/                         # données
│   ├── leaf_sample.dart            # LeafSample(id, assetPath, simulatedCategory, visualSigns, …)
│   ├── plant_observation.dart      # PlantObservation(id, imageId, category, date, notes, …) + JSON
│   ├── leaf_category.dart          # enum des 3 catégories (libellé, icône, couleur)
│   └── analysis_result.dart        # résultat (catégorie, score, mode, probabilités)
├── data/                           # jeu d'essai et règles
│   ├── leaf_catalog.dart           # 9 images + catégories + signes visuels
│   ├── simulation_rules.dart       # règle image → catégorie, score fictif
│   ├── category_sheets.dart        # contenu des fiches (symptômes, limites, conseils)
│   └── history_stats.dart          # statistiques + export CSV
├── services/                       # état partagé et logique
│   ├── observation_store.dart      # historique (ChangeNotifier) + SharedPreferences + filtres
│   ├── analysis_settings.dart      # mode simulation / modèle
│   ├── app_preferences.dart        # thème clair/sombre, avertissement accepté
│   ├── shell_controller.dart       # onglet actif de la barre du bas
│   ├── leaf_classifier.dart        # interface du classifieur (remplaçable dans les tests)
│   ├── tflite_leaf_classifier.dart # inférence TFLite (Android / iOS)
│   └── classifier_factory*.dart    # choix mobile / web
├── screens/
│   ├── splash_screen.dart          # écran de lancement animé
│   ├── onboarding_screen.dart      # guide d'utilisation + avertissement
│   ├── app_shell.dart              # barre de navigation (4 onglets)
│   ├── home_screen.dart            # 1. Accueil
│   ├── gallery_screen.dart         # 2. Galerie
│   ├── analysis_screen.dart        # 3. Analyse
│   ├── sheet_screen.dart           # 4. Fiche
│   ├── history_screen.dart         # 5. Historique
│   ├── stats_screen.dart           # bonus : statistiques
│   └── about_model_screen.dart     # bonus : métriques et limites du modèle
├── theme/app_theme.dart            # charte graphique (couleurs, police Poppins)
└── widgets/                        # composants réutilisables (image, jauge, squelette…)
assets/leaves/   # 9 images + SOURCES.md (provenance et licence)
assets/model/    # modèle TFLite, labels.txt, metrics.json
assets/fonts/    # Poppins (OFL) + DejaVu
ml/              # script + notebook d'entraînement, log et résultats
docs/            # conformité au sujet, script de démo, choix techniques, captures
test/            # tests unitaires et widget
```

## 7. Captures d'écran à fournir

Le sujet demande des captures de la liste, de l'interaction et du résultat simulé. Sur l'émulateur : bouton « appareil photo » de la barre latérale, ou `flutter screenshot`. À prendre :
1. Accueil
2. Galerie avec l'Image 03 sélectionnée
3. Analyse : résultat « Taches visibles (simulation) »
4. Analyse en mode modèle : probabilités + « Concorde avec les données locales »
5. Fiche avec la note remplie
6. Historique filtré (ex. catégorie « Taches visibles »)
7. Écran « Le modèle IA » (métriques)

Rangez-les dans `docs/screenshots/`. Ce dossier contient déjà des captures de la version web, à remplacer par celles de l'émulateur.

La vérification point par point du sujet est dans `docs/CONFORMITE_SUJET.md`.

## 8. Crédits

* Images et données d'entraînement : PlantVillage Dataset, CC BY-SA 3.0 (voir `assets/leaves/SOURCES.md`).
* MobileNetV2 : Sandler et al., 2018 (poids ImageNet fournis par Keras).
* Police Poppins : Indian Type Foundry, licence SIL OFL 1.1 (`assets/fonts/Poppins-OFL.txt`).
* Paquets Flutter : provider, shared_preferences, tflite_flutter, image, image_picker.
