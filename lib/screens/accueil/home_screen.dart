import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/leaf_catalog.dart';
import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';
import '../../services/ia/analysis_mode_settings.dart';
import '../../services/stockage/app_preferences.dart';
import '../../services/stockage/observation_store.dart';
import '../../services/navigation/bottom_tab_controller.dart';
import '../../widgets/commun/date_formatter.dart';
import '../../widgets/feuille/leaf_image.dart';
import '../../widgets/commun/analysis_mode_banner.dart';
import '../camera/photo_actions.dart';
import '../ia/about_model_screen.dart';
import '../demarrage/onboarding_screen.dart';

/// Écran 1 — Accueil : présentation et accès aux observations.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Bonjour' : (h < 18 ? 'Bon après-midi' : 'Bonsoir');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ObservationStore>();
    final settings = context.watch<AnalysisSettings>();
    final shell = context.read<ShellController>();
    final obs = store.observations;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.eco, color: scheme.onPrimary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting(),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                      Text('PlantDoctor AI', style: theme.textTheme.titleLarge),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  key: const Key('open-guide'),
                  tooltip: 'Guide d’utilisation',
                  icon: const Icon(Icons.help_outline),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const OnboardingScreen(replay: true))),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  key: const Key('toggle-theme'),
                  tooltip: 'Thème clair / sombre',
                  icon: Icon(theme.brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    context.read<AppPreferences>().toggleDark(theme.brightness);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Carte héros
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E5631), Color(0xFF4E8B3A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF1E5631).withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 10)),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    right: -18,
                    top: -18,
                    child: Icon(Icons.eco,
                        size: 140, color: Colors.white.withValues(alpha: 0.10)),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Observer une feuille',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        'Choisissez une image, lancez l’analyse et obtenez une fiche descriptive : '
                        'saine, taches visibles ou jaunissement.',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const Key('start-observation'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF1E5631),
                          minimumSize: const Size(0, 48),
                        ),
                        icon: const Icon(Icons.center_focus_strong_outlined),
                        label: const Text('Nouvelle observation'),
                        onPressed: () => shell.goTo(ShellController.gallery),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Photos réelles : caméra ou galerie du téléphone (modèle TFLite).
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    key: const Key('take-photo'),
                    icon: Icons.photo_camera_outlined,
                    title: 'Prendre une photo',
                    subtitle: 'Caméra · flash, zoom',
                    onTap: () => takePhotoAndAnalyse(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    key: const Key('import-photo'),
                    icon: Icons.photo_library_outlined,
                    title: 'Importer depuis la galerie',
                    subtitle: 'Photos du téléphone',
                    onTap: () => importPhotoAndAnalyse(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Mode d’analyse', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<AnalysisMode>(
              segments: const [
                ButtonSegment(
                    value: AnalysisMode.simulation,
                    icon: Icon(Icons.science_outlined),
                    label: Text('Simulation')),
                ButtonSegment(
                    value: AnalysisMode.model,
                    icon: Icon(Icons.memory),
                    label: Text('Modèle réel')),
              ],
              selected: {settings.mode},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                settings.mode = s.first;
              },
            ),
            const SizedBox(height: 8),
            ModeBanner(mode: settings.mode),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    key: const Key('open-history'),
                    icon: Icons.history,
                    title: 'Historique',
                    subtitle: '${obs.length} observation(s)',
                    onTap: () => shell.goTo(ShellController.history),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.psychology_outlined,
                    title: 'Le modèle IA',
                    subtitle: 'Métriques, limites',
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AboutModelScreen())),
                  ),
                ),
              ],
            ),
            if (obs.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                    child: Text('Dernières observations',
                        style: theme.textTheme.titleMedium)),
                TextButton(
                    onPressed: () => shell.goTo(ShellController.history),
                    child: const Text('Tout voir')),
              ]),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: obs.length > 8 ? 8 : obs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final o = obs[i];
                    return SizedBox(
                      width: 120,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(children: [
                            LeafImage(
                                assetPath: findSample(o.imageId)?.assetPath,
                                filePath: o.imagePath,
                                width: 120,
                                height: 96,
                                borderRadius: BorderRadius.circular(18)),
                            Positioned(
                              left: 6,
                              top: 6,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: o.category.color,
                                child: Icon(o.category.icon,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text(o.category.label,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge),
                          Text(formatDay(o.date),
                              style: theme.textTheme.labelSmall),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            const DisclaimerCard(),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ActionCard(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              Text(subtitle,
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
