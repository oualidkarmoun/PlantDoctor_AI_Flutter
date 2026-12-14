import 'package:flutter/material.dart';

import '../widgets/placeholder_section.dart';

/// Écran Analyse.
///
/// TODO(responsable) : Aperçu de l’image, indicateur de chargement, résultat simulé.
class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyse')),
      body: const PlaceholderSection(
        title: 'Analyse',
        description: 'Aperçu de l’image, indicateur de chargement, résultat simulé.',
      ),
    );
  }
}
