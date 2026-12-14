/// Les 3 catégories DESCRIPTIVES du projet (ce ne sont pas des diagnostics).
enum LeafCategory { saine, taches, jaunissement }

extension LeafCategoryLabel on LeafCategory {
  /// Libellé court, par exemple pour un filtre.
  String get label {
    switch (this) {
      case LeafCategory.saine:
        return 'Feuille saine';
      case LeafCategory.taches:
        return 'Taches visibles';
      case LeafCategory.jaunissement:
        return 'Jaunissement';
    }
  }

  /// Libellé d'un résultat, clairement marqué comme simulé.
  String get simulatedLabel => '$label (simulation)';
}
