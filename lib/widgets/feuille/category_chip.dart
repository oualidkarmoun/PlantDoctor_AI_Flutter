import 'package:flutter/material.dart';

import '../../models/leaf_category.dart';

/// Pastille colorée de catégorie (le texte passe à la ligne si besoin).
class CategoryChip extends StatelessWidget {
  final LeafCategory category;
  final bool simulated;
  const CategoryChip(
      {super.key, required this.category, this.simulated = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: category.color, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              simulated ? '${category.label} (simulation)' : category.label,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
