import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/history_statistics.dart';
import '../../data/leaf_catalog.dart';
import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';
import '../../services/stockage/observation_store.dart';
import '../../services/navigation/bottom_tab_controller.dart';
import '../../widgets/commun/empty_state.dart';

/// Statistiques de l'historique : répartition, activité, accord du modèle.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const _days = ['lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ObservationStore>();
    final s = computeStats(store.observations,
        now: DateTime.now(),
        expectedOf: (id) => findSample(id)?.simulatedCategory);
    final theme = Theme.of(context);
    final maxDay =
        s.last7Days.fold<int>(1, (m, d) => d.count > m ? d.count : m);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: s.total == 0
          ? EmptyState(
              key: const Key('stats-empty'),
              icon: Icons.insights_outlined,
              title: 'Pas encore de statistiques',
              message: 'Elles apparaîtront après vos premières observations.',
              actionLabel: 'Nouvelle observation',
              onAction: () =>
                  context.read<ShellController>().goTo(ShellController.gallery),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(children: [
                  _Tile(
                      value: '${s.total}',
                      label: 'observations',
                      key: const Key('stats-total')),
                  _Tile(
                      value: '${s.byMode[AnalysisMode.simulation]}',
                      label: 'simulations'),
                  _Tile(
                      value: '${s.byMode[AnalysisMode.model]}',
                      label: 'analyses modèle'),
                ]),
                const SizedBox(height: 16),
                Text('Répartition par catégorie',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final c in LeafCategory.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Icon(c.icon, color: c.color, size: 20),
                      const SizedBox(width: 8),
                      SizedBox(width: 120, child: Text(c.label)),
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: s.share(c)),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                                value: v, minHeight: 14, color: c.color),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('${s.byCategory[c]}',
                            textAlign: TextAlign.right),
                      ),
                    ]),
                  ),
                const SizedBox(height: 20),
                Text('Activité des 7 derniers jours',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                SizedBox(
                  height: 140,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final d in s.last7Days)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text('${d.count}',
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: 4),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: d.count / maxDay),
                                duration: const Duration(milliseconds: 700),
                                builder: (_, v, __) => Container(
                                  height: 4 + 86 * v,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(_days[d.day.weekday - 1],
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.insights),
                    title: Text(
                        'Catégorie la plus observée : ${s.mostFrequent!.label}'),
                    subtitle: Text(s.modelChecked == 0
                        ? 'Aucune analyse du modèle sur les images de la galerie pour l’instant.'
                        : 'Modèle IA : ${s.modelAgreements}/${s.modelChecked} résultats identiques '
                            'aux données locales de la galerie.'),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Statistiques de vos observations, pas un bilan sanitaire.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String value;
  final String label;
  const _Tile({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        color: scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            Text(value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold)),
            Text(label,
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: scheme.onPrimaryContainer, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
