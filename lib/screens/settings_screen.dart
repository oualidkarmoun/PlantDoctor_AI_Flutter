import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/analysis_result.dart';
import '../services/analysis_settings.dart';
import '../services/app_preferences.dart';
import '../widgets/pd_ui.dart';
import 'about_model_screen.dart';
import 'onboarding_screen.dart';

/// Paramètres (maquette Figma « 19 · Paramètres ») : thème, mode d'analyse,
/// accès au guide et aux informations sur le modèle.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final settings = context.watch<AnalysisSettings>();

    Widget modeRow(AnalysisMode m, IconData icon, String title, String sub) {
      final on = settings.mode == m;
      return Material(
        color: on ? scheme.primaryContainer : theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          key: Key('settings-mode-${m.name}'),
          borderRadius: BorderRadius.circular(15),
          onTap: () {
            HapticFeedback.selectionClick();
            settings.mode = m;
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              PdIconBox(
                  icon: icon,
                  background:
                      on ? scheme.primaryContainer : pdCardColor(context)),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600)),
                      Text(sub,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                    ]),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? scheme.primary : Colors.transparent,
                  border:
                      Border.all(color: on ? scheme.primary : scheme.outline),
                ),
                child: on
                    ? Icon(Icons.check, size: 13, color: scheme.onPrimary)
                    : null,
              ),
            ]),
          ),
        ),
      );
    }

    Widget linkRow(
            {required Key key,
            required IconData icon,
            required String title,
            required String sub,
            required VoidCallback onTap}) =>
        PdCard(
          key: key,
          padding: const EdgeInsets.all(15),
          onTap: onTap,
          child: Row(children: [
            PdIconBox(icon: icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600)),
                    Text(sub,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                  ]),
            ),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ]),
        );

    return Scaffold(
      appBar: const PdTopBar(title: 'Paramètres', back: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const PdHeading(
              title: 'Vos préférences',
              subtitle: 'Personnalisez votre espace d’observation.'),
          const SizedBox(height: 16),
          const PdSectionLabel('Apparence'),
          const SizedBox(height: 8),
          PdCard(
            padding: const EdgeInsets.all(15),
            child: Row(children: [
              const PdIconBox(icon: Icons.dark_mode_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Mode sombre',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(dark ? 'Thème sombre actif' : 'Thème clair actif',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                    ]),
              ),
              Switch(
                key: const Key('settings-dark'),
                value: dark,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  context.read<AppPreferences>().toggleDark(theme.brightness);
                },
              ),
            ]),
          ),
          const SizedBox(height: 16),
          const PdSectionLabel('Mode d’analyse'),
          const SizedBox(height: 8),
          PdCard(
            padding: const EdgeInsets.all(15),
            child: Column(children: [
              modeRow(AnalysisMode.simulation, Icons.eco_outlined,
                  'Simulation locale', 'Résultats d’exemple, sans modèle'),
              const SizedBox(height: 9),
              modeRow(AnalysisMode.model, Icons.auto_awesome_outlined,
                  'Modèle IA', 'Indices proposés par le modèle'),
            ]),
          ),
          const SizedBox(height: 16),
          linkRow(
            key: const Key('settings-about'),
            icon: Icons.info_outline,
            title: 'À propos du modèle IA',
            sub: 'Fonctionnement et limites',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AboutModelScreen())),
          ),
          const SizedBox(height: 10),
          linkRow(
            key: const Key('settings-guide'),
            icon: Icons.help_outline,
            title: 'Guide d’utilisation',
            sub: 'Revoir les étapes et l’avertissement',
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const OnboardingScreen(replay: true))),
          ),
          const SizedBox(height: 24),
          const Center(
              child: PdSectionLabel('PlantDoctor AI · carnet pédagogique')),
        ],
      ),
    );
  }
}
