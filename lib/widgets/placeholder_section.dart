import 'package:flutter/material.dart';

/// Widget temporaire affiché tant qu'un écran n'est pas encore codé.
/// À supprimer quand tous les écrans sont terminés.
class PlaceholderSection extends StatelessWidget {
  final String title;
  final String description;

  const PlaceholderSection({
    super.key,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(description, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
