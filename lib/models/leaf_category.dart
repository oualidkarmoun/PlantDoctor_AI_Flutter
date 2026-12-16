import 'package:flutter/material.dart';

/// Les 3 catégories DESCRIPTIVES du projet (pas des diagnostics).
enum LeafCategory { saine, taches, jaunissement }

extension LeafCategoryInfo on LeafCategory {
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

  IconData get icon {
    switch (this) {
      case LeafCategory.saine:
        return Icons.eco;
      case LeafCategory.taches:
        return Icons.blur_on;
      case LeafCategory.jaunissement:
        return Icons.wb_sunny_outlined;
    }
  }

  Color get color {
    switch (this) {
      case LeafCategory.saine:
        return const Color(0xFF2E7D32);
      case LeafCategory.taches:
        return const Color(0xFF8D4E2A);
      case LeafCategory.jaunissement:
        return const Color(0xFFC79100);
    }
  }

  /// Retrouve une catégorie à partir de son nom (JSON, class_labels.txt du modèle).
  static LeafCategory? fromName(String? name) {
    for (final c in LeafCategory.values) {
      if (c.name == name?.trim()) return c;
    }
    return null;
  }
}
