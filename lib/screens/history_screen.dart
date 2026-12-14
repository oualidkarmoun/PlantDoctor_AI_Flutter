import 'package:flutter/material.dart';

import '../widgets/placeholder_section.dart';

/// Écran Historique.
///
/// TODO(responsable) : Observations avec date, image, catégorie et notes, filtres.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: const PlaceholderSection(
        title: 'Historique',
        description: 'Observations avec date, image, catégorie et notes, filtres.',
      ),
    );
  }
}
