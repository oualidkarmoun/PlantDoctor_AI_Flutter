import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/leaf_catalog.dart';
import '../models/leaf_category.dart';
import '../services/app_preferences.dart';
import '../services/observation_store.dart';
import '../services/shell_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/date_format.dart';
import '../widgets/leaf_image.dart';
import '../widgets/mode_selector.dart';
import '../widgets/pd_ui.dart';
import 'onboarding_screen.dart';
import 'settings_screen.dart';

/// Écran 1 — Accueil (maquette Figma « 07 · Accueil »).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ObservationStore>();
    final shell = context.read<ShellController>();
    final obs = store.observations;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Barre supérieure : marque + 3 boutons ronds
            SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  const PdLogo(size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('PlantDoctor AI',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 19, fontWeight: FontWeight.w600)),
                  ),
                  PdRoundButton(
                    key: const Key('open-guide'),
                    icon: Icons.help_outline,
                    tooltip: 'Guide d’utilisation',
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const OnboardingScreen(replay: true))),
                  ),
                  const SizedBox(width: 8),
                  PdRoundButton(
                    key: const Key('toggle-theme'),
                    icon: theme.brightness == Brightness.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    tooltip: 'Thème clair / sombre',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context
                          .read<AppPreferences>()
                          .toggleDark(theme.brightness);
                    },
                  ),
                  const SizedBox(width: 8),
                  PdRoundButton(
                    key: const Key('open-settings'),
                    icon: Icons.settings_outlined,
                    tooltip: 'Paramètres',
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen())),
                  ),
                ]),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  const _HeroCard(),
                  const SizedBox(height: 14),
                  Text('Mode d’analyse',
                      style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 7),
                  const ModeSelector(),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('start-observation'),
                    icon: const Icon(Icons.center_focus_strong_outlined,
                        size: 20),
                    label: const Text('Nouvelle observation'),
                    onPressed: () => shell.goTo(ShellController.gallery),
                  ),
                  const SizedBox(height: 12),
                  PdCard(
                    key: const Key('open-history'),
                    onTap: () => shell.goTo(ShellController.history),
                    child: Row(children: [
                      const PdIconBox(icon: Icons.schedule),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Mon historique',
                                  style: theme.textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600)),
                              Text(_count(obs.length),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant)),
                            ]),
                      ),
                      Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                    ]),
                  ),
                  if (obs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                          child: Text('Dernières observations',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600))),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => shell.goTo(ShellController.history),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text('Tout voir',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.primary)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 5),
                    for (final o in obs.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PdCard(
                          radius: 13,
                          shadow: false,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 7),
                          onTap: () => shell.goTo(ShellController.history),
                          child: Row(children: [
                            LeafImage(
                                assetPath: findSample(o.imageId)?.assetPath,
                                filePath: o.imagePath,
                                width: 36,
                                height: 36,
                                borderRadius: BorderRadius.circular(8)),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        findSample(o.imageId)?.plant ??
                                            'Photo personnelle',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600)),
                                    Text(o.category.label,
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: theme.brightness ==
                                                    Brightness.dark
                                                ? Color.lerp(o.category.color,
                                                    Colors.white, 0.4)
                                                : o.category.strong)),
                                  ]),
                            ),
                            Text(formatRelativeDay(o.date),
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(color: scheme.onSurfaceVariant)),
                          ]),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _count(int n) => n == 0
      ? 'Aucune observation pour l’instant'
      : '$n observation${n > 1 ? 's' : ''} enregistrée${n > 1 ? 's' : ''}';
}

/// Bandeau « Carnet botanique » : fond vert profond + photo fondue à droite.
class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: Container(
        constraints: const BoxConstraints(minHeight: 160),
        color: AppColors.forestDeep,
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 190,
              child: Image.asset('assets/images/cover_tomate.jpg',
                  fit: BoxFit.cover, excludeFromSemantics: true),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.forestDeep,
                      AppColors.forestDeep,
                      Color(0x00153D26)
                    ],
                    stops: [0, 0.45, 0.8],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('CARNET BOTANIQUE',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD4E8BA))),
                  SizedBox(height: 6),
                  Text('Observer\nle végétal',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 28,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  SizedBox(height: 8),
                  Text('Apprenez à lire les indices\nvisibles sur une feuille.',
                      style: TextStyle(
                          fontSize: 12, height: 1.3, color: Color(0xFFF5FAF2))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
