import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/leaf_catalog.dart';
import '../../models/leaf_sample.dart';
import '../../widgets/feuille/leaf_image.dart';
import '../analyse/analysis_screen.dart';
import '../camera/photo_actions.dart';

/// Écran 2 — Galerie : images de feuilles avec sélection.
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

  Future<void> _pickPhoto() async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
                'Analyser ma photo avec le modèle IA embarqué (fonctionne hors ligne).'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Prendre une photo'),
            subtitle: const Text('Flash, zoom et cadre pour la feuille'),
            onTap: () => Navigator.pop(ctx, true),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Importer depuis la galerie'),
            onTap: () => Navigator.pop(ctx, false),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (camera == null || !mounted) return;
    camera
        ? await takePhotoAndAnalyse(context)
        : await importPhotoAndAnalyse(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items =
        leafCatalog.where((s) => _plant == null || s.plant == _plant).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Galerie')),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Card(
                      color: scheme.secondaryContainer,
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        key: const Key('my-photo'),
                        enabled: !kIsWeb,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        leading: CircleAvatar(
                          backgroundColor: scheme.secondary,
                          child: Icon(Icons.add_a_photo_outlined,
                              color: scheme.onSecondary),
                        ),
                        title: const Text('Analyser ma photo',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(kIsWeb
                            ? 'Disponible dans l’application Android / iOS'
                            : 'Appareil photo ou galerie du téléphone · modèle IA'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _pickPhoto,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (final p in [null, ..._plants])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(p ?? 'Toutes'),
                              selected: _plant == p,
                              onSelected: (_) => setState(() => _plant = p),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _selected == null
                            ? 'Touchez une image pour la sélectionner.'
                            : '${_selected!.displayName} sélectionnée (${_selected!.plant}).',
                        key: ValueKey(_selected?.id),
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.82),
                    itemCount: items.length,
                    itemBuilder: (context, i) => _LeafCard(
                      sample: items[i],
                      selected: items[i].id == _selected?.id,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selected =
                            items[i].id == _selected?.id ? null : items[i]);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(
                  top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.5))),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('analyse-button'),
                icon: const Icon(Icons.center_focus_strong),
                label: const Text("Analyser l'image"),
                // Désactivé tant qu'aucune image n'est sélectionnée.
                onPressed: _selected == null ? null : _analyse,
              ),
            ),
          ),
        ],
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
    return AnimatedScale(
      scale: selected ? 0.96 : 1,
      duration: const Duration(milliseconds: 150),
      child: GestureDetector(
        key: Key('tile-${sample.id}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.5),
                width: selected ? 3 : 1),
            boxShadow: selected
                ? [
                    BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6))
                  ]
                : const [],
          ),
          padding: const EdgeInsets.all(6),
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
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    if (selected)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: scheme.primary,
                          child: Icon(Icons.check,
                              size: 18, color: scheme.onPrimary),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
                child: Row(children: [
                  Expanded(
                    child: Text(sample.displayName,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  Icon(Icons.local_florist_outlined,
                      size: 14, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 2),
                  Text(sample.plant,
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
