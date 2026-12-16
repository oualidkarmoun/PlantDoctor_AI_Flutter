import 'package:flutter/material.dart';

import '../../models/analysis_result.dart';

/// Bandeau obligatoire : "simulation locale" ou "modèle IA expérimental".
class ModeBanner extends StatelessWidget {
  final AnalysisMode mode;
  const ModeBanner({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final sim = mode == AnalysisMode.simulation;
    final color = sim ? Colors.blueGrey : Colors.deepPurple;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(sim ? Icons.science_outlined : Icons.memory,
              color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mode.badge,
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? color.shade100
                      : color.shade800,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rappel "pas un diagnostic, pas de traitement".
class DisclaimerCard extends StatelessWidget {
  const DisclaimerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: scheme.onTertiaryContainer),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                "Ceci n'est pas un diagnostic phytosanitaire. L'application ne "
                "prescrit aucun traitement. Pour toute décision agricole, "
                "demandez l'avis d'une personne qualifiée.",
              ),
            ),
          ],
        ),
      ),
    );
  }
}
