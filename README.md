# PlantDoctor AI — Mini-projet 09 (Flutter)

Application Flutter de démonstration : choisir une feuille dans une galerie,
lancer une **analyse simulée** (pas de vrai modèle IA), lire une fiche
d'observation et garder un historique.

## Lancer le projet

```bash
flutter pub get
flutter run
flutter test
```

## Organisation des fichiers

```
lib/
  main.dart                    Point d'entrée + navigation (Accueil / Galerie / Historique)
  models/
    leaf_sample.dart           LeafSample(id, assetPath, simulatedCategory, visualSigns)
    plant_observation.dart     PlantObservation(id, imageId, category, date, notes)
  data/
    leaf_catalog.dart          Catalogue local des images (≥ 6)
    category_sheets.dart       Contenu des fiches par catégorie
  screens/
    home_screen.dart           Accueil
    gallery_screen.dart        Galerie
    analysis_screen.dart       Analyse (chargement + résultat simulé)
    sheet_screen.dart          Fiche
    history_screen.dart        Historique (+ filtres)
  widgets/                     Widgets réutilisables
assets/leaves/                 Images des feuilles (+ sources des images)
test/                          Tests
```

## Répartition (à compléter par l'équipe)

| Membre | Fichiers |
|---|---|
| … | |
| … | |
| … | |

## Règles de travail en équipe

1. Chacun travaille sur **sa propre branche** (`git checkout -b prenom/ecran`).
2. On modifie **seulement ses fichiers**. Pour `main.dart`, `models/` et `pubspec.yaml`
   (partagés), on prévient l'équipe avant.
3. On ouvre une Pull Request vers `main`, un autre membre relit, puis on fusionne.
4. Avant de pousser : `flutter analyze` et `flutter test` doivent passer.
