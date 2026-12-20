import 'package:flutter/material.dart';

import '../data/category_sheets.dart';
import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import 'pd_ui.dart';

/// Composants d'affichage d'une analyse, communs à l'écran de résultat
/// et au détail d'une observation de l'historique.

/// Couleur de catégorie lisible sur le fond courant (clair / sombre).
Color categoryInk(BuildContext context, LeafCategory c) =>
    Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(c.color, Colors.white, 0.35)!
        : c.strong;

/// Fond doux de la catégorie (clair / sombre).
Color categorySoft(BuildContext context, LeafCategory c) =>
    Theme.of(context).brightness == Brightness.dark
        ? c.color.withValues(alpha: 0.24)
        : c.container;

/// En-tête du résultat : icône de catégorie, nom et résumé.
class ResultHeaderCard extends StatelessWidget {
  final AnalysisResult result;
  final String overline;
  const ResultHeaderCard(
      {super.key,
      required this.result,
      this.overline = 'RÉSULTAT DE L’ANALYSE'});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = result.category;
    final ink = categoryInk(context, c);
    return PdCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(overline,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                          color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Row(children: [
                    PdIconBox(
                      icon: c.icon,
                      size: 36,
                      radius: 12,
                      background: categorySoft(context, c),
                      foreground: ink,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(c.label,
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 23,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: ink)),
                    ),
                  ]),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: categorySoft(context, c),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(categorySheets[c]!.summary,
                style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: ink)),
          ),
          if (result.secondaryDisease != null) ...[
            const SizedBox(height: 10),
            PdNotice(
                icon: result.secondaryDisease!.icon,
                text:
                    '${result.secondaryDisease == LeafCategory.taches ? 'Des taches sont aussi présentes' : 'Un jaunissement est aussi présent'} : ${((result.diseaseShares[result.secondaryDisease!] ?? 0) * 100).round()} % des symptômes. La feuille est à la fois jaunie et tachée.'),
          ],
        ],
      ),
    );
  }
}

/// « Répartition des symptômes » d'une feuille malade : la part de taches
/// et de jaunissement (total 100 %), car une feuille peut avoir les deux.
/// Pas de confiance affichée. Une feuille saine n'a pas cette carte : son
/// en-tête « Feuille saine » suffit (voir [showsSymptomCard]).
class ProbabilityCard extends StatelessWidget {
  final AnalysisResult result;
  const ProbabilityCard({super.key, required this.result});

  /// La carte n'a de sens que pour une feuille malade analysée par le modèle.
  static bool showsSymptomCard(AnalysisResult r) =>
      !r.isHealthy && r.probabilities.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shares = result.diseaseShares;
    final probs = shares.keys.toList()
      ..sort((a, b) => shares[b]!.compareTo(shares[a]!));
    final ms = result.inferenceTime?.inMilliseconds;
    return PdCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.insights_rounded, size: 19, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Répartition des symptômes',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface)),
            ),
            if (ms != null)
              PdTag(
                text: '$ms ms',
                icon: Icons.bolt_rounded,
                background: scheme.surfaceContainerHigh,
                foreground: scheme.onSurfaceVariant,
              ),
          ]),
          const SizedBox(height: 4),
          Text('Feuille malade : part de chaque symptôme visible.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 12),
          for (final c in probs) ...[
            _ProbabilityRow(
              category: c,
              value: shares[c] ?? 0,
              selected: c == result.category,
            ),
            if (c != probs.last) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _ProbabilityRow extends StatelessWidget {
  final LeafCategory category;
  final double value;
  final bool selected;
  const _ProbabilityRow(
      {required this.category, required this.value, required this.selected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = value.clamp(0.0, 1.0);
    final ink = categoryInk(context, category);
    return Row(children: [
      Icon(category.icon,
          size: 18, color: selected ? ink : scheme.onSurfaceVariant),
      const SizedBox(width: 9),
      Expanded(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(category.label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant)),
            ),
            Text('${(v * 100).round()} %',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: selected ? ink : scheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 5),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (_, x, __) => ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: x,
                minHeight: selected ? 8 : 6,
                color: selected
                    ? category.color
                    : category.color.withValues(alpha: 0.45),
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

/// Fiche descriptive de la catégorie : indices visibles, conseils, limites.
class CategorySheetSections extends StatelessWidget {
  final LeafCategory category;

  /// Afficher le résumé de la catégorie en tête de « Ce que l’on observe »
  /// (fiche d’observation : son en-tête ne le montre pas).
  final bool showSummary;
  const CategorySheetSections(
      {super.key, required this.category, this.showSummary = false});

  @override
  Widget build(BuildContext context) {
    final sheet = categorySheets[category]!;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          icon: Icons.visibility_outlined,
          title: 'Ce que l’on observe',
          intro: showSummary ? sheet.summary : null,
          items: sheet.visibleSymptoms,
          dot: category.color,
        ),
        const SizedBox(height: 11),
        _SectionCard(
          icon: Icons.checklist_rounded,
          title: 'Recommandations',
          items: sheet.recommendations,
          dot: scheme.primary,
          tinted: true,
        ),
        const SizedBox(height: 11),
        _SectionCard(
          icon: Icons.info_outline_rounded,
          title: 'À savoir',
          items: sheet.limits,
          dot: scheme.outline,
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> items;
  final Color dot;
  final bool tinted;
  final String? intro;
  const _SectionCard(
      {required this.icon,
      required this.title,
      this.intro,
      required this.items,
      required this.dot,
      this.tinted = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = tinted ? scheme.onPrimaryContainer : scheme.onSurface;
    final muted = tinted ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 18, color: tinted ? fg : scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w600, color: fg)),
          ),
        ]),
        if (intro != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(intro!,
                style: TextStyle(fontSize: 12.5, height: 1.4, color: muted)),
          ),
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                margin: const EdgeInsets.only(top: 6, right: 9, left: 4),
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              Expanded(
                  child: Text(t,
                      style: TextStyle(
                          fontSize: 12.5, height: 1.4, color: muted))),
            ]),
          ),
      ],
    );
    return tinted
        ? PdTintCard(padding: const EdgeInsets.all(16), child: content)
        : PdCard(padding: const EdgeInsets.all(16), child: content);
  }
}
