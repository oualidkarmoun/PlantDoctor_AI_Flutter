# PlantDoctor AI 🌿

Application mobile Flutter qui observe une feuille de plante à partir d'une photo
et la classe dans une de 3 catégories descriptives : **feuille saine**,
**taches visibles** ou **jaunissement**. L'analyse est faite **sur le téléphone,
hors ligne**, par un modèle d'IA que nous avons entraîné (MobileNetV2, TFLite).

Mini-projet 09 — Développement mobile multiplateforme, ENIAD Berkane, filière IA, 2026-2027.

> ⚠️ Ce n'est **pas** un diagnostic phytosanitaire. L'application décrit ce qui
> est visible sur la feuille et ne prescrit **aucun traitement**.

---

## Ce que fait l'application

1. **Prendre une photo** avec la caméra de l'application, ou **choisir une photo** dans la galerie du téléphone.
2. **Vérifier la photo** dans l'écran « Nouvelle analyse », puis lancer l'analyse ou **reprendre la photo**.
3. **Analyse en 2 étapes**, sans Internet :
   * Google ML Kit vérifie que la photo montre bien une plante, sinon la photo est refusée avec une explication ;
   * le modèle TFLite classe la feuille : saine, taches ou jaunissement.
4. **Résultat** : la catégorie, et pour une feuille malade la répartition des symptômes (part de taches et de jaunissement). Aucun score de confiance n'est affiché.
5. **Fiche d'observation** : indices visibles, conseils de vérification, limites, et une note personnelle.
6. **Historique** : toutes les observations enregistrées, avec leur photo, leur date et leur note.

## Fonctionnalités

| Fonctionnalité | Détail | Où dans le code |
|---|---|---|
| Caméra intégrée | Aperçu en direct, cadre pour placer la feuille, flash, zoom (pincement ou curseur), mise au point au toucher, changement de caméra. La photo est recadrée sur le cadre. | `screens/camera_screen.dart`, `services/photo_service.dart` |
| Photo de la galerie | Sélecteur de photos Android, sans permission | `screens/gallery_screen.dart`, `services/photo_service.dart` |
| Reprendre la photo | Bouton sous « Lancer l'analyse » : rouvre la caméra (ou la galerie) et remplace la photo | `screens/analysis_screen.dart`, `widgets/photo_capture.dart` |
| « Est-ce une feuille ? » | Google ML Kit Image Labeling, modèle embarqué. Si besoin, la zone verte de la photo est recadrée puis vérifiée à nouveau. | `services/mlkit_leaf_detector.dart`, `services/leaf_crop.dart` |
| Modèle IA embarqué | MobileNetV2 en TFLite. Le classifieur lit tout seul la taille d'entrée et le format du modèle. | `services/tflite_leaf_classifier.dart` |
| Fiche d'observation | Contenu descriptif par catégorie, note personnelle, enregistrement dans l'historique | `screens/sheet_screen.dart`, `data/category_sheets.dart` |
| Historique | Groupé par jour, filtre par catégorie et par date, recherche dans les notes, modification des notes, suppression avec « Annuler » | `screens/history_screen.dart`, `services/observation_store.dart` |
| Détail d'une observation | Photo, analyse complète, fiche, note, PDF, suppression | `screens/observation_detail_screen.dart` |
| Rapport PDF | Photo, résultat, fiche et note ; aperçu, téléchargement, partage et impression | `services/pdf_report_service.dart`, `screens/pdf_preview_screen.dart` |
| Partage | Photo et résultat vers WhatsApp, e-mail, etc. | `services/share_service.dart` |
| Export CSV | L'historique filtré est copié dans le presse-papiers (séparateur `;`, lisible par Excel) | `data/history_stats.dart` |
| Statistiques | Chiffres clés, répartition par catégorie, activité des 7 derniers jours | `screens/stats_screen.dart`, `data/history_stats.dart` |
| Rappels de suivi | Après un résultat « taches » ou « jaunissement », une notification rappelle de revérifier la plante (après 1, 3 ou 7 jours) | `services/reminder_service.dart` |
| Widget Android | Affiche la dernière analyse sur l'écran d'accueil du téléphone | `services/home_widget_service.dart`, `android/.../PlantDoctorWidgetProvider.kt` |
| Paramètres | Thème clair / sombre, vibrations, rappels et leur fréquence, revoir le guide | `screens/settings_screen.dart`, `services/app_preferences.dart` |
| Guide d'utilisation | Au premier démarrage, avec un avertissement à accepter ; on peut le revoir | `screens/onboarding_screen.dart` |
| Interface | Écran de démarrage animé, barre de navigation à 4 onglets avec un bouton caméra au centre, police Poppins, mode sombre, vibrations | `screens/app_shell.dart`, `screens/splash_screen.dart`, `theme/app_theme.dart`, `widgets/` |

Toutes les données restent sur le téléphone (SharedPreferences et dossier de l'application). Aucun compte n'est nécessaire.

## Le modèle IA

* **Données** : PlantVillage (Hughes & Salathé 2015, CC BY-SA 3.0), photos en couleur. 29 classes d'origine sont regroupées en 3 catégories : `saine`, `taches`, `jaunissement` (correspondance complète dans `assets/model/metrics.json`).
* **Équilibrage** : 5 000 images par catégorie, réparties en 10 500 pour l'entraînement (3 500 par catégorie), 2 250 pour la validation et 2 250 pour le test. Un second jeu de test indépendant compte 1 000 images par catégorie.
* **Modèle** : MobileNetV2 pré-entraîné sur ImageNet, tête dense entraînée, puis fine-tuning des 60 dernières couches (label smoothing 0,1, arrêt anticipé).
* **Résultats** :

  | Jeu | Images | Accuracy |
  |---|---|---|
  | Test | 2 250 | **98,3 %** |
  | Test indépendant | 3 000 | **98,0 %** |

  F1 sur le test : saine 0,987, taches 0,976, jaunissement 0,985.
* **Fichier** : `assets/model/plantdoctor_mnv2.tflite` (4,5 Mo). Entrée `[1, 224, 224, 3]`, pixels RGB 0-255 (la normalisation est dans le modèle). Sortie : une probabilité par catégorie (`assets/model/labels.txt`).
* **Limites** : PlantVillage contient des photos de laboratoire (une feuille sur fond uni). Sur des photos prises au champ, les résultats seront moins bons. Il n'y a que 3 catégories et aucune validation agronomique.

Le dossier `ml/` contient tout ce qu'il faut pour refaire le modèle livré (détails dans `ml/README.md`) :

* `train_plantdoctor.py` et `PlantDoctor_training_colab.ipynb` : entraînement (Google Colab avec GPU, ou PC) ;
* `retester_modele.py` : recalcule les scores du fichier `.tflite` final sans ré-entraîner ;
* `resultats_retest/` : scores et prédictions image par image des deux jeux de test.

## Installation

Prérequis : **Flutter 3.47.x** (de 3.47.0 à 3.47.9, Dart 3.13), Android Studio, et un téléphone Android en mode développeur ou un émulateur.

> Toute l'équipe utilise Flutter 3.47.x. C'est imposé dans `pubspec.yaml` : avec
> une autre version (3.48, 3.50…), `flutter pub get` s'arrête avec le message
> *« requires Flutter SDK version >=3.47.0 <3.48.0 »*. Sans cette règle,
> `pubspec.lock` serait regénéré différemment sur chaque PC.
>
> Changer de version (dans le dossier où Flutter est installé) :
>
> ```bash
> flutter --version
> git -C <dossier_flutter> fetch --tags
> git -C <dossier_flutter> checkout 3.47.9
> flutter --version            # doit afficher 3.47.x
> ```

```bash
flutter pub get
flutter doctor
```

## Lancement

```bash
flutter devices                # repérer le téléphone
flutter run                    # mode debug
flutter build apk --release    # APK : build/app/outputs/flutter-apk/app-release.apk
```

L'application est faite pour **Android** (testée sur un Samsung Galaxy A10s, Android 11).
Le modèle TFLite et ML Kit utilisent du code natif : la version web s'ouvre
dans un cadre de téléphone pour montrer l'interface, mais ne peut pas analyser de photo.

## Tests

```bash
flutter analyze   # aucun problème
flutter test      # 43 tests
```

| Fichier | Ce qui est testé |
|---|---|
| `test/widget_flow_test.dart` | Parcours complet photo → analyse → fiche → historique, bouton « Reprendre la photo », photo refusée, guide et avertissement, mode sombre, statistiques, export CSV, image manquante |
| `test/decision_test.dart` | Choix de la catégorie : « saine » seulement si saine > taches + jaunissement ; parts des symptômes |
| `test/tflite_classifier_test.dart` | Lecture de la sortie du modèle (float32, uint8, int8, logits) et des labels |
| `test/device_features_test.dart` | Rappels, réglages vibrations / rappels, texte de partage, widget Android |
| `test/observation_store_test.dart` | Sauvegarde et rechargement, notes, suppression et annulation, filtres, JSON abîmé |
| `test/history_stats_test.dart` | Statistiques et export CSV |
| `test/pdf_report_test.dart` | Génération du rapport PDF |
| `test/photo_service_test.dart` | Recadrage, réduction à 1 024 px, chemin de la photo gardé |
| `integration_test/model_on_device_test.dart` | Sur un vrai téléphone : le modèle TFLite et ML Kit (feuille acceptée, objet refusé). `flutter test integration_test -d <appareil>` |

## Organisation du code

```
lib/
├── main.dart                 # démarrage, Provider, thèmes
├── models/                   # catégorie, résultat d'analyse, observation
├── data/                     # contenu des fiches, statistiques et CSV
├── services/                 # photos, ML Kit, modèle TFLite, historique, PDF,
│                             # partage, rappels, vibrations, widget, préférences
├── screens/                  # démarrage, guide, accueil, caméra, galerie, analyse,
│                             # fiche, historique, détail, PDF, statistiques, paramètres
├── theme/app_theme.dart      # couleurs et police
└── widgets/                  # composants réutilisables
assets/model/   # modèle TFLite, labels.txt, metrics.json
assets/images/  # logo et images du guide
assets/fonts/   # Poppins (OFL) et DejaVu Sans
android/        # projet Android et widget d'écran d'accueil
ml/             # entraînement et retest du modèle (scripts, notebook, résultats)
docs/           # choix techniques, script de démo
test/           # tests unitaires et widget
```

## Crédits

* Données d'entraînement : PlantVillage Dataset, CC BY-SA 3.0.
* MobileNetV2 : Sandler et al., 2018 (poids ImageNet fournis par Keras).
* Google ML Kit Image Labeling (modèle de base embarqué).
* Police Poppins : Indian Type Foundry, licence SIL OFL 1.1 (`assets/fonts/Poppins-OFL.txt`).
* Paquets Flutter : camera, image_picker, google_mlkit_image_labeling, tflite_flutter, image, provider, shared_preferences, path_provider, pdf, printing, share_plus, flutter_local_notifications, timezone, home_widget, vibration.
