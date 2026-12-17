# Choix techniques et répartition du travail

## Choix de widgets

| Besoin | Widget | Raison |
|---|---|---|
| Navigation principale | `NavigationBar` (Material 3) + `IndexedStack` | 4 onglets comme une app du Play Store ; chaque onglet garde son état (sélection, filtres). |
| Lancement, guide | `AnimationController` (logo), `PageView` + points indicateurs | Écran de lancement animé ; guide en 5 pages qu'on peut passer. |
| Galerie | `SliverGrid` + `GestureDetector` + `AnimatedScale`, `ChoiceChip` (filtre par plante) | Grille performante, sélection animée et cochée. |
| Choix du mode | `SegmentedButton` | Deux options exclusives, très lisible. |
| Aperçu de l'image | `SliverAppBar` + `FlexibleSpaceBar` + `Hero` | L'image « glisse » de la galerie vers l'analyse et se replie au défilement. |
| Chargement | Squelette animé + `LinearProgressIndicator` | Indicateur de chargement demandé, plus moderne qu'un simple rond. |
| Résultat | `CustomPainter` (jauge circulaire animée), `TweenAnimationBuilder` (barres) | Score lisible et étiqueté « fictif » ou « confiance ». |
| Fiche | `ListView` de `Card` (widget `SectionCard`) | Sections claires : symptômes, limites, conseils. |
| Notes | `TextField` (300 caractères max), `AlertDialog` pour modifier | Saisie simple. |
| Filtres | `FilterChip` (catégories), `ChoiceChip` (dates), `showDatePicker`, champ de recherche | Filtre par catégorie **et** par date, comme demandé. |
| Suppression | `Dismissible` (glisser) + `IconButton` + `SnackBar` « Annuler » | Évite les suppressions accidentelles. |
| Rafraîchir | `RefreshIndicator` | « Tirer pour rafraîchir » l'historique. |
| Retour tactile | `HapticFeedback` | Vibration légère à la sélection, au résultat, à la suppression. |
| Image manquante | `Image.asset(errorBuilder: …)` (widget `LeafImage`) | Affiche « Image introuvable » au lieu de planter. |
| États vides | widget `EmptyState` | Illustration + bouton d'action. |

## Navigation

* **Barre du bas** (`AppShell`) : Accueil, Galerie, Historique, Statistiques. L'onglet actif est un état partagé (`ShellController`), ce qui permet à l'accueil d'ouvrir la galerie, et à la fiche d'ouvrir l'historique.
* **Parcours** avec `Navigator.push` / `MaterialPageRoute` : Galerie → Analyse → Fiche. Après « Ajouter à l'historique », `popUntil` revient à la barre du bas, onglet Historique, pour que le bouton retour ne retourne pas sur une fiche déjà enregistrée.
* **Démarrage** : écran de lancement → guide d'utilisation → application.

## Gestion d'état

| État | Portée | Solution |
|---|---|---|
| Historique des observations | Partagé (Accueil, Fiche, Historique, Statistiques, badge) + persistant | `ObservationStore extends ChangeNotifier` via `ChangeNotifierProvider`, JSON dans `SharedPreferences` |
| Mode simulation / modèle | Partagé (Accueil, Analyse) | `AnalysisSettings extends ChangeNotifier` |
| Onglet actif | Partagé | `ShellController extends ChangeNotifier` |
| Thème, avertissement accepté | Partagé + persistant | `AppPreferences extends ChangeNotifier` |
| Classifieur | Service partagé | `Provider<LeafClassifier>` (interface, remplacée par un faux dans les tests) |
| Image sélectionnée, chargement, résultat, filtres, note, page du guide | Local à un écran | `StatefulWidget` + `setState` |

## Répartition du travail (à adapter avec les noms du groupe)

| Membre | Tâches |
|---|---|
| Membre 1 | Modèles Dart, catalogue d'images et sources/licences, règles de simulation, fiches |
| Membre 2 | Charte graphique, écrans Accueil, Galerie, Analyse, navigation, guide, widgets communs |
| Membre 3 | Fiche, Historique (notes, suppression, filtres, export), statistiques, persistance, tests |
| Membre 4 (ou partagé) | Partie IA : dataset, notebook d'entraînement, export TFLite, intégration et écran « Le modèle IA » |

Si vous êtes seule ou en binôme, regroupez les lignes (par exemple : membre 1 = lignes 1 et 2, membre 2 = lignes 3 et 4).
