import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/history_stats.dart';
import '../data/leaf_catalog.dart';
import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../services/observation_store.dart';
import '../services/shell_controller.dart';
import '../widgets/date_format.dart';
import '../widgets/empty_state.dart';
import '../widgets/pd_ui.dart';

/// Statistiques (maquette Figma « 17 · Statistiques ») : chiffres clés,
/// répartition par catégorie, activité des 7 derniers jours, accord du modèle.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ObservationStore>();
    final obs = store.observations;
    final s = computeStats(obs,
        now: DateTime.now(),
        expectedOf: (id) => findSample(id)?.simulatedCategory);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final plants = {
      for (final o in obs) findSample(o.imageId)?.plant ?? 'photo:${o.id}'
    }.length;
    final maxDay =
        s.last7Days.fold<int>(1, (m, d) => d.count > m ? d.count : m);
    final title = TextStyle(
        fontSize: 16, fontWeight: FontWeight.w600, color: scheme.onSurface);
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Scaffold(
      appBar: const PdTopBar(title: 'Statistiques'),
      body: s.total == 0
          ? EmptyState(
              key: const Key('stats-empty'),
              icon: Icons.insights_outlined,
              title: 'Pas encore de chiffres',
              message: 'Ils apparaîtront après vos premières observations.',
              actionLabel: 'Nouvelle observation',
              onAction: () =>
                  context.read<ShellController>().goTo(ShellController.gallery),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              children: [
                const PdHeading(
                    title: 'Votre carnet en chiffres',
                    subtitle: 'Aperçu des observations enregistrées'),
                const SizedBox(height: 13),
                Row(children: [
                  Expanded(
                    child: _KeyFigure(
                      key: const Key('stats-total'),
                      icon: Icons.bar_chart,
                      value: '${s.total}',
                      label: 'Observations',
                      strong: true,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _KeyFigure(
                      icon: Icons.eco_outlined,
                      value: '$plants',
                      label: 'Plantes observées',
                    ),
                  ),
                ]),
                const SizedBox(height: 13),
                PdCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Indices visuels', style: title),
                      Text('Répartition par catégorie', style: muted),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 10,
                          child: Row(children: [
                            for (final c in LeafCategory.values)
                              if ((s.byCategory[c] ?? 0) > 0)
                                Expanded(
                                  flex: s.byCategory[c]!,
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 2),
                                    decoration: BoxDecoration(
                                        color: c.color,
                                        borderRadius: BorderRadius.circular(3)),
                                  ),
                                ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final c in LeafCategory.values)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                  color: c.color, shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(c.label,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500))),
                            Text('${s.byCategory[c]}',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                          ]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                PdCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text('Activité', style: title)),
                        Text(
                            '${s.last7Days.first.day.day}–${formatShortDay(s.last7Days.last.day)}',
                            style:
                                muted?.copyWith(fontWeight: FontWeight.w500)),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        for (final d in s.last7Days)
                          Expanded(
                            child: Tooltip(
                              message:
                                  '${formatShortDay(d.day)} : ${d.count} observation(s)',
                              child: Column(children: [
                                Container(
                                  width: 26,
                                  height: 58,
                                  alignment: Alignment.bottomCenter,
                                  decoration: BoxDecoration(
                                      color: scheme.surfaceContainer,
                                      borderRadius: BorderRadius.circular(7)),
                                  child: TweenAnimationBuilder<double>(
                                    tween:
                                        Tween(begin: 0, end: d.count / maxDay),
                                    duration: const Duration(milliseconds: 700),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, v, __) => Container(
                                      width: 26,
                                      height: d.count == 0 ? 5 : 8 + 50 * v,
                                      decoration: BoxDecoration(
                                        color: d.count == 0
                                            ? scheme.outlineVariant
                                            : scheme.primary,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text('${d.day.day}',
                                    style: muted?.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500)),
                              ]),
                            ),
                          ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                PdTintCard(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.insights,
                            size: 20, color: scheme.onPrimaryContainer),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'Catégorie la plus observée : ${s.mostFrequent!.label}',
                                  style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 3),
                              Text(
                                  '${s.byMode[AnalysisMode.simulation]} simulation(s) · '
                                  '${s.byMode[AnalysisMode.model]} analyse(s) du modèle. '
                                  '${s.modelChecked == 0 ? 'Aucune analyse du modèle sur les images de la galerie pour l’instant.' : 'Modèle IA : ${s.modelAgreements}/${s.modelChecked} résultats identiques aux données locales.'}',
                                  style: const TextStyle(
                                      fontSize: 12.5, height: 1.4)),
                            ],
                          ),
                        ),
                      ]),
                ),
                const SizedBox(height: 11),
                Text(
                  'Statistiques de vos observations, pas un bilan sanitaire.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
            ),
    );
  }
}

/// Grand chiffre : vert forêt (principal) ou vert clair.
class _KeyFigure extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool strong;
  const _KeyFigure(
      {super.key,
      required this.icon,
      required this.value,
      required this.label,
      this.strong = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = strong ? scheme.onPrimary : scheme.onPrimaryContainer;
    return PdCard(
      color: strong ? scheme.primary : scheme.primaryContainer,
      shadow: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: fg),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 32,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: fg)),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w500, color: fg)),
      ]),
    );
  }
}
