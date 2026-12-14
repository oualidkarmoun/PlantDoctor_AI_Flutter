import 'package:flutter/material.dart';

import '../widgets/placeholder_section.dart';

/// Écran Galerie.
///
/// TODO(responsable) : Images de feuilles avec sélection, puis ouverture de l’analyse.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Galerie')),
      body: const PlaceholderSection(
        title: 'Galerie',
        description: 'Images de feuilles avec sélection, puis ouverture de l’analyse.',
      ),
    );
  }
}
