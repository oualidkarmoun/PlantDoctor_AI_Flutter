# Choix techniques et répartition du travail

PlantDoctor AI — Mini-projet 09, ENIAD Berkane, filière IA, 2026-2027.

## Choix de widgets

| Besoin | Widget | Raison |
|---|---|---|
| Navigation principale | `NavigationBar` (Material 3) + `IndexedStack` | 4 onglets (Accueil, Galerie, Historique, Statistiques) avec un bouton caméra au centre ; chaque onglet garde son état (filtres, défilement). |
| Lancement, guide | `AnimationController` (logo), `PageView` + points indicateurs | Écran de lancement animé ; guide en plusieurs pages qu'on peut passer, avec un avertissement à accepter. |
| Caméra | `CameraPreview` + `GestureDetector` (pincement, toucher) + `Slider` + `ChoiceChip` (1x, 2x, 4x) + `CustomPainter` (cadre) | Aperçu en direct, zoom, mise au point au toucher, cadre pour placer la feuille. |
| Photo de la galerie | `image_picker` (sélecteur de photos Android) | Aucune permission à demander. |
| Photo analysée | `Hero` + widget `LeafImage` (`Image.file`, `errorBuilder`) | La photo « glisse » d'un écran à l'autre ; « Image introuvable » au lieu de planter si le fichier a disparu. |
| Analyse en cours | `AnimationController` + `CustomPainter` (balayage), `LinearProgressIndicator`, étapes | Montre ce que fait l'app pendant l'analyse. |
| Résultat | `AnimatedSwitcher`, `TweenAnimationBuilder` (barres animées) | Apparition du résultat ; répartition des symptômes (taches / jaunissement) pour une feuille malade, sans score de confiance. |
| Fiche | `ListView` de cartes (`PdCard`, `SectionCard`) | Sections claires : indices visibles, conseils de vérification, limites. |
| Notes | `TextField` (300 caractères max), `Dialog` pour modifier | Saisie simple. |
| Filtres de l'historique | Pastilles `PdPill` (catégories, dates), `showDatePicker`, champ de recherche | Filtre par catégorie **et** par date, recherche dans les notes. |
| Suppression | `Dismissible` (glisser) + `SnackBar` « Annuler » | Évite les suppressions accidentelles. |
| Rafraîchir | `RefreshIndicator` | « Tirer pour rafraîchir » l'historique. |
| Rapport PDF | `PdfPreview` (paquet `printing`) | Aperçu, téléchargement, partage et impression. |
| Paramètres | `Switch`, `SwitchListTile`, `DropdownButton` | Thème, vibrations, rappels et leur fréquence (1, 3 ou 7 jours). |
| Retour tactile | `HapticFeedback` + paquet `vibration` | Vibration légère à la sélection, au résultat, à la suppression. |
| Chargement, états vides | Widgets `Skeleton` et `EmptyState` | Squelette animé pendant le chargement ; illustration + bouton d'action quand une liste est vide. |

## Navigation

* **Barre du bas** (`AppShell`) : Accueil, Galerie, Historique, Statistiques, et au centre le bouton caméra « Analyser ma photo ». L'onglet actif est un état partagé (`ShellController`), ce qui permet par exemple à la fiche d'ouvrir l'onglet Historique.
* **Parcours** avec `Navigator.push` / `MaterialPageRoute` : Caméra (ou Galerie) → Nouvelle analyse → Résultat → Fiche. « Reprendre la photo » remplace l'écran par celui de la nouvelle photo (`pushReplacement`). Après l'enregistrement de la fiche, `popUntil` revient à la barre du bas, onglet Historique, pour que le bouton retour ne revienne pas sur une fiche déjà enregistrée.
* **Démarrage** : écran de lancement → guide d'utilisation → application.

## Gestion d'état

| État | Portée | Solution |
|---|---|---|
| Historique des observations | Partagé (Accueil, Fiche, Historique, Statistiques, widget Android) + persistant | `ObservationStore extends ChangeNotifier` via `ChangeNotifierProvider`, JSON dans `SharedPreferences` |
| Thème, vibrations, rappels, guide déjà vu | Partagé + persistant | `AppPreferences extends ChangeNotifier`, `SharedPreferences` |
| Onglet actif | Partagé | `ShellController extends ChangeNotifier` |
| Modèle IA | Service partagé | `Provider<LeafClassifier>` (interface : un faux classifieur la remplace dans les tests) |
| Vérification « est-ce une feuille ? » | Service partagé | `Provider<LeafDetector>` (ML Kit sur le téléphone, « tout accepter » sur le web et dans les tests) |
| Photo, chargement, résultat, filtres, note, page du guide | Local à un écran | `StatefulWidget` + `setState` |

## Répartition du travail

Chaque membre a une partie d'environ 1 500 à 1 700 lignes, une partie visible dans l'application et ses propres tests. Chacun doit pouvoir expliquer sa partie au professeur **et** le parcours complet de l'application.

| Membre | Partie |
|---|---|
| **Oualid Karmoun** | Base de données et design |
| **Mohammed Kouchih** | Intelligence artificielle (modèle et ML Kit) |
| **Mohemmed Amine Hsini** | Entrée dans l'app, photo et navigation |
| **Ahmed Rmili** | Analyse, résultat et fiche |
| **Konaté Abdlkarime** | Historique, statistiques et fonctions du téléphone |

Les chemins ci-dessous sont dans `lib/` sauf indication contraire.

### 1. Oualid Karmoun — Base de données et design

* **Stockage** :
  * `services/observation_store.dart` : historique (ajout, modification, suppression, filtres), enregistré en JSON
  * `models/plant_observation.dart` : une observation et sa conversion en JSON
  * `services/app_preferences.dart` : réglages enregistrés
  * `services/photo_service.dart` : copie des photos dans le dossier de l'application
  * `data/history_stats.dart` : statistiques et export CSV
* **Design** :
  * `theme/app_theme.dart` : couleurs, police Poppins, mode sombre
  * `widgets/pd_ui.dart` : composants de l'interface (cartes, pastilles, barres, boutons)
  * Widgets communs : `widgets/empty_state.dart`, `skeleton.dart`, `leaf_image.dart`, `section_card.dart`, `category_chip.dart`, `date_format.dart`
  * `screens/splash_screen.dart` : écran de lancement
* **Tests** : `test/observation_store_test.dart`, `test/history_stats_test.dart`, `test/photo_service_test.dart`
* **Questions possibles** : Où sont enregistrées les données ? Pourquoi pas SQLite ou Firebase ? Que se passe-t-il si le JSON est abîmé ? Pourquoi copier les photos ? Comment marche le mode sombre ?

### 2. Mohammed Kouchih — Intelligence artificielle

* **Entraînement** (hors de `lib/`) : `ml/train_plantdoctor.py`, `ml/PlantDoctor_training_colab.ipynb`, `ml/retester_modele.py`, `ml/resultats_retest/`, `assets/model/` (modèle, `labels.txt`, `metrics.json`)
* **Modèle dans l'app** :
  * `services/tflite_leaf_classifier.dart` : chargement du modèle TFLite et analyse d'une image
  * `services/leaf_classifier.dart` : choix de la catégorie à partir des probabilités
  * `models/analysis_result.dart`, `models/leaf_category.dart` : résultat et 3 catégories
  * `services/classifier_factory*.dart` : version téléphone ou web
* **ML Kit, « est-ce une feuille ? »** : `services/mlkit_leaf_detector.dart`, `services/leaf_crop.dart` (zone verte, recadrage), `services/leaf_detector.dart`
* **Tests** : `test/tflite_classifier_test.dart`, `test/decision_test.dart`, `test/leaf_crop_test.dart`, `integration_test/model_on_device_test.dart` (sur le téléphone)
* **Questions possibles** : Pourquoi MobileNetV2 ? Comment avez-vous obtenu 98 % ? Quelles données ? Quelles limites ? Comment l'app refuse-t-elle un objet ? Pourquoi l'analyse marche-t-elle hors ligne ?

### 3. Mohemmed Amine Hsini — Entrée dans l'app, photo et navigation

* `main.dart` : démarrage, `MultiProvider`, thèmes
* `screens/onboarding_screen.dart` : guide d'utilisation et avertissement
* `screens/home_screen.dart` : accueil
* `screens/app_shell.dart`, `services/shell_controller.dart` : barre du bas et bouton caméra
* `screens/camera_screen.dart` : caméra (flash, zoom, mise au point, cadre)
* `screens/gallery_screen.dart`, `widgets/photo_capture.dart` : photo de la galerie, ouverture de l'analyse
* **Tests** (dans `test/widget_flow_test.dart`) : « Test 1 : la galerie ouvre les photos du téléphone », « premier lancement : avertissement à accepter », « nouvelle analyse : Reprendre la photo »
* **Questions possibles** : Comment marche la navigation entre les écrans ? C'est quoi Provider ? Comment gérez-vous la permission de la caméra ? Pourquoi recadrer la photo sur le cadre ? Que se passe-t-il si l'app passe en arrière-plan avec la caméra ouverte ?

### 4. Ahmed Rmili — Analyse, résultat et fiche

* `screens/analysis_screen.dart` : Nouvelle analyse, Reprendre la photo, Analyse en cours, Résultat, photo refusée
* `widgets/analysis_widgets.dart` : carte du résultat, répartition des symptômes, sections de la fiche
* `screens/sheet_screen.dart` : fiche d'observation, note, enregistrement
* `data/category_sheets.dart` : contenu des fiches (indices, conseils, limites)
* `widgets/edit_notes_dialog.dart` : modification d'une note
* **Tests** (dans `test/widget_flow_test.dart`) : « Tests 2-3-4 : photo → modèle IA → fiche → historique », « photo refusée », « image manquante »
* **Questions possibles** : Que fait l'app entre la photo et le résultat ? Pourquoi aucun pourcentage de confiance n'est affiché ? Pourquoi aucun traitement n'est proposé ? Que voit l'utilisateur si la photo n'est pas une feuille ?

### 5. Konaté Abdlkarime — Historique, statistiques et fonctions du téléphone

* `screens/history_screen.dart` : historique (filtres, recherche, suppression et annulation, export CSV)
* `screens/observation_detail_screen.dart` : détail d'une observation
* `screens/stats_screen.dart` : statistiques
* `services/pdf_report_service.dart`, `screens/pdf_preview_screen.dart` : rapport PDF
* `services/share_service.dart` : partage (WhatsApp, e-mail)
* `services/reminder_service.dart` : notifications de rappel
* `services/vibration_service.dart` : vibration au résultat
* `services/home_widget_service.dart` et `android/app/src/main/kotlin/ma/eniad/plant_doctor_ai/PlantDoctorWidgetProvider.kt` : widget d'écran d'accueil
* `screens/settings_screen.dart` : paramètres
* **Tests** : `test/device_features_test.dart`, `test/pdf_report_test.dart` et, dans `test/widget_flow_test.dart`, « historique : filtre, modification et suppression », « export CSV », « mode sombre et écran statistiques »
* **Questions possibles** : Comment le PDF est-il généré et où est-il enregistré ? Comment la notification arrive-t-elle après 3 jours ? Comment marche le widget Android ? Comment filtrez-vous par date ?

## Comment chacun trouve sa partie

1. **Ouvrir un fichier** : dans VS Code, `Ctrl+P`, puis taper le nom (par exemple `camera_screen`).
2. **Lire le commentaire en haut du fichier** : chaque fichier commence par des lignes `///` qui expliquent en français ce qu'il fait.
3. **Chercher où une fonction est utilisée** : `Ctrl+Shift+F`, puis taper son nom (par exemple `saveToDownloads`, `check(`, `add(`). Sur un nom, `F12` va à sa définition.
4. **Partir de l'écran** : ouvrir l'app sur son écran, puis chercher dans le code un texte affiché (par exemple `Ctrl+Shift+F` sur « Lancer l'analyse » mène à `analysis_screen.dart`).
5. **Lire le README** : le tableau « Fonctionnalités » donne le fichier de chaque fonctionnalité.
6. **Lancer ses tests**, par exemple `flutter test test/observation_store_test.dart`, puis lire ce qu'ils vérifient.

## Le parcours complet (à savoir par tous)

1. Photo avec la caméra de l'app, ou choix dans la galerie ; la photo est copiée dans le dossier de l'application.
2. Écran « Nouvelle analyse » : « Lancer l'analyse » ou « Reprendre la photo ».
3. Google ML Kit vérifie que la photo montre une plante ; sinon, elle est refusée avec une explication.
4. Le modèle TFLite (MobileNetV2) classe la feuille : saine, taches ou jaunissement, sur le téléphone et hors ligne.
5. Résultat, puis fiche d'observation avec une note personnelle.
6. Enregistrement dans l'historique : JSON dans `SharedPreferences`, photo dans le dossier de l'application. Ensuite : statistiques, PDF, partage, rappel et widget Android.
