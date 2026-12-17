import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/observation_store.dart';
import '../services/shell_controller.dart';
import '../widgets/photo_capture.dart';
import 'gallery_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'stats_screen.dart';

/// Structure principale : 4 onglets + barre de navigation en bas,
/// avec au centre (entre Galerie et Historique) le bouton caméra
/// « Analyser ma photo ».
/// IndexedStack garde l'état de chaque onglet (sélection, filtres…).
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  /// Position du bouton caméra dans la barre (ce n'est pas un onglet).
  static const _cameraSlot = 2;

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellController>();
    final count =
        context.select<ObservationStore, int>((s) => s.observations.length);
    return Scaffold(
      body: IndexedStack(
        index: shell.index,
        children: const [
          HomeScreen(),
          GalleryScreen(),
          HistoryScreen(),
          StatsScreen()
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
              top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant)),
        ),
        child: NavigationBar(
          // Onglets 0-1 avant la caméra, 2-3 après : on décale l'indice.
          selectedIndex:
              shell.index < _cameraSlot ? shell.index : shell.index + 1,
          onDestinationSelected: (i) {
            if (i == _cameraSlot) return; // géré par le bouton lui-même
            HapticFeedback.selectionClick();
            shell.goTo(i < _cameraSlot ? i : i - 1);
          },
          destinations: [
            const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Accueil'),
            const NavigationDestination(
                icon: Icon(Icons.photo_library_outlined),
                selectedIcon: Icon(Icons.photo_library),
                label: 'Galerie'),
            const _CameraButton(),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.history_outlined),
              ),
              selectedIcon: const Icon(Icons.history),
              label: 'Historique',
            ),
            const NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'Statistiques'),
          ],
        ),
      ),
    );
  }
}

/// Bouton rond central : photo (appareil photo ou téléphone) -> modèle IA.
class _CameraButton extends StatelessWidget {
  const _CameraButton();

  void _open(BuildContext context) {
    HapticFeedback.lightImpact();
    captureAndAnalysePhoto(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // La barre fusionne chaque emplacement en un « onglet » accessible :
    // il lui faut une action de toucher (onTap) pour les lecteurs d'écran.
    return Semantics(
      button: true,
      label: 'Analyser ma photo',
      onTap: () => _open(context),
      excludeSemantics: true,
      child: Center(
        child: Tooltip(
          message: 'Analyser ma photo',
          child: Material(
            key: const Key('nav-camera'),
            color: scheme.primary,
            shape: const CircleBorder(),
            elevation: 3,
            shadowColor: scheme.primary.withValues(alpha: 0.4),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _open(context),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(Icons.photo_camera_outlined,
                    color: scheme.onPrimary, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
