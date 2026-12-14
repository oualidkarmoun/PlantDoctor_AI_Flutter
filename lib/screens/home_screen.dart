import 'package:flutter/material.dart';

import '../widgets/placeholder_section.dart';

/// Écran Accueil.
///
/// TODO(responsable) : Présentation de l’application et accès aux observations.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accueil')),
      body: const PlaceholderSection(
        title: 'Accueil',
        description: 'Présentation de l’application et accès aux observations.',
      ),
    );
  }
}
