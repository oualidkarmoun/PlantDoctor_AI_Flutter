import 'package:flutter/material.dart';

import '../widgets/placeholder_section.dart';

/// Écran Fiche.
///
/// TODO(responsable) : Catégorie, symptômes visibles, limites, conseils de vérification.
class SheetScreen extends StatelessWidget {
  const SheetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fiche')),
      body: const PlaceholderSection(
        title: 'Fiche',
        description: 'Catégorie, symptômes visibles, limites, conseils de vérification.',
      ),
    );
  }
}
