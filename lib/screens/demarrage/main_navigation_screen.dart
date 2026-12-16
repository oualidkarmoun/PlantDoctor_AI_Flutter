import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/stockage/observation_store.dart';
import '../../services/navigation/bottom_tab_controller.dart';
import '../galerie/gallery_screen.dart';
import '../historique/history_screen.dart';
import '../accueil/home_screen.dart';
import '../historique/stats_screen.dart';

/// Structure principale : 4 onglets + barre de navigation en bas.
/// IndexedStack garde l'état de chaque onglet (sélection, filtres…).
class AppShell extends StatelessWidget {
  const AppShell({super.key});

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
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.index,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          shell.goTo(i);
        },
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Accueil'),
          const NavigationDestination(
              icon: Icon(Icons.eco_outlined),
              selectedIcon: Icon(Icons.eco),
              label: 'Galerie'),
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
    );
  }
}
