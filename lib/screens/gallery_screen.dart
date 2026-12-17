import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/pd_ui.dart';
import '../widgets/photo_capture.dart';

/// Écran 2 — Galerie : choisir une photo de feuille dans la galerie
/// du téléphone, puis l'analyser avec le modèle IA.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  void _pick(BuildContext context) {
    HapticFeedback.lightImpact();
    pickAndAnalysePhoto(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    Widget tip(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            PdIconBox(icon: icon, size: 34),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: muted)),
          ]),
        );

    return Scaffold(
      appBar: const PdTopBar(title: 'Galerie'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          const PdHeading(
            title: 'Choisir une photo',
            subtitle: 'Importez une photo de feuille depuis votre téléphone.',
          ),
          const SizedBox(height: 16),
          PdCard(
            key: const Key('gallery-pick-card'),
            onTap: () => _pick(context),
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            child: Column(children: [
              PdIconBox(
                  icon: Icons.photo_library_outlined, size: 64, radius: 20),
              const SizedBox(height: 14),
              Text('Galerie du téléphone',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Touchez pour parcourir vos photos',
                  textAlign: TextAlign.center, style: muted),
            ]),
          ),
          const SizedBox(height: 16),
          const PdSectionLabel('Pour un bon résultat'),
          tip(Icons.crop_free, 'Une seule feuille, bien visible et centrée.'),
          tip(Icons.wb_sunny_outlined,
              'Lumière naturelle, sans reflet ni ombre forte.'),
          tip(Icons.center_focus_strong_outlined,
              'Photo nette, prise de près.'),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        white: true,
        child: FilledButton.icon(
          key: const Key('gallery-pick'),
          icon: const Icon(Icons.photo_library_outlined, size: 20),
          label: const Text('Ouvrir la galerie'),
          onPressed: () => _pick(context),
        ),
      ),
    );
  }
}
