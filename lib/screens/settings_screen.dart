import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/app_preferences.dart';
import '../widgets/pd_ui.dart';
import 'onboarding_screen.dart';

/// Paramètres (maquette Figma « 19 · Paramètres ») : thème et guide.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final prefs = context.watch<AppPreferences>();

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
          const PdSectionLabel('Préférences d’analyse'),
          const SizedBox(height: 8),
          PdCard(
              padding: const EdgeInsets.all(15),
              child: Column(children: [
                const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.language),
                    title: Text('Langue'),
                    subtitle: Text('Français')),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibrations'),
                    subtitle: const Text('Retour haptique après une analyse'),
                    value: prefs.vibrationEnabled,
                    onChanged: prefs.setVibrationEnabled),
              ])),
          const SizedBox(height: 16),
          const PdSectionLabel('Rappels'),
          const SizedBox(height: 8),
          PdCard(
              padding: const EdgeInsets.all(15),
              child: Column(children: [
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Rappels de suivi'),
                    subtitle: const Text(
                        'Après une analyse avec taches ou jaunissement'),
                    value: prefs.remindersEnabled,
                    onChanged: prefs.setRemindersEnabled),
                if (prefs.remindersEnabled)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Fréquence'),
                      trailing: DropdownButton<int>(
                          value: prefs.reminderDays,
                          items: const [
                            DropdownMenuItem(value: 1, child: Text('1 jour')),
                            DropdownMenuItem(value: 3, child: Text('3 jours')),
                            DropdownMenuItem(value: 7, child: Text('7 jours'))
                          ],
                          onChanged: (v) {
                            if (v != null) prefs.setReminderDays(v);
                          })),
              ])),
          const SizedBox(height: 16),
          linkRow(
            key: const Key('settings-guide'),
            icon: Icons.help_outline,
            title: 'Guide d’utilisation',
            sub: 'Revoir les étapes',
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
