import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/leaf_catalog.dart';
import '../models/leaf_sample.dart';
import '../widgets/leaf_image.dart';
import '../widgets/pd_ui.dart';
import 'analysis_screen.dart';

/// Écran 2 — Galerie (maquette Figma « 08 · Galerie » / « 08b · sélection »).
/// La photo personnelle passe par le bouton caméra de la barre du bas.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  // État LOCAL à l'écran -> setState suffit.
  LeafSample? _selected;
  String? _plant; // filtre par plante (null = toutes)

  List<String> get _plants =>
      {for (final s in leafCatalog) s.plant}.toList()..sort();

  void _analyse() {
    final sample = _selected;
    if (sample == null) return;
    HapticFeedback.lightImpact();
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => AnalysisScreen(sample: sample)));
  }

  @override
  Widget build(BuildContext context) {
    final items =
        leafCatalog.where((s) => _plant == null || s.plant == _plant).toList();
    final sel = _selected;

    return Scaffold(
      appBar: const PdTopBar(title: 'Galerie'),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            sliver: SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                layoutBuilder: (c, prev) => Stack(
                    alignment: Alignment.topLeft,
                    children: [...prev, if (c != null) c]),
                child: PdHeading(
                  key: ValueKey(sel?.id),
                  title: 'Choisir une feuille',
                  subtitle: sel == null
                      ? '${leafCatalog.length} photos de référence · touchez une image'
                      : '${sel.displayName} sélectionnée (${sel.plant}).',
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            sliver: SliverToBoxAdapter(
              child: Wrap(spacing: 5, runSpacing: 5, children: [
                for (final p in [null, ..._plants])
                  PdPill(
                    key: Key('plant-${p ?? 'all'}'),
                    label: p ?? 'Toutes',
                    selected: _plant == p,
                    onTap: () => setState(() => _plant = p),
                  ),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: 170 / 146),
              itemCount: items.length,
              itemBuilder: (context, i) => _LeafCard(
                sample: items[i],
                selected: items[i].id == sel?.id,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _selected = items[i].id == sel?.id ? null : items[i]);
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        white: true,
        child: FilledButton.icon(
          key: const Key('analyse-button'),
          icon: const Icon(Icons.center_focus_strong_outlined, size: 20),
          label: const Text('Analyser'),
          // Désactivé tant qu'aucune image n'est sélectionnée.
          onPressed: sel == null ? null : _analyse,
        ),
      ),
    );
  }
}

class _LeafCard extends StatelessWidget {
  final LeafSample sample;
  final bool selected;
  final VoidCallback onTap;
  const _LeafCard(
      {required this.sample, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: '${sample.plant}, ${sample.displayName}',
      child: GestureDetector(
        key: Key('tile-${sample.id}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: pdCardColor(context),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
                color: selected ? scheme.primary : Colors.transparent,
                width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'leaf-${sample.id}',
                      child: LeafImage(
                          assetPath: sample.assetPath,
                          borderRadius: BorderRadius.circular(13)),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: AnimatedScale(
                        scale: selected ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: scheme.primary,
                          child: Icon(Icons.check,
                              size: 16, color: scheme.onPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(5, 6, 5, 2),
                child: Row(children: [
                  Expanded(
                    child: Text(sample.plant,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                  Text('N° ${sample.id.replaceAll(RegExp(r'[^0-9]'), '')}',
                      style: TextStyle(
                          fontSize: 11, color: scheme.onSurfaceVariant)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
