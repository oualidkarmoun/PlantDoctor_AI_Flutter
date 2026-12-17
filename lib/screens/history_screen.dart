import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/history_stats.dart';
import '../data/leaf_catalog.dart';
import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../models/plant_observation.dart';
import '../services/observation_store.dart';
import '../services/shell_controller.dart';
import '../widgets/date_format.dart';
import '../widgets/empty_state.dart';
import '../widgets/leaf_image.dart';
import '../widgets/pd_ui.dart';

/// Écran 5 — Historique (maquettes Figma « 14 », « 15 » et « 16 ») :
/// observations avec date, image, catégorie et notes.
/// Filtre par catégorie et par date, recherche dans les notes,
/// modification des notes et suppression (avec annulation).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final Set<LeafCategory> _categories = {};
  DateFilter _dateFilter = DateFilter.all;
  DateTime? _day;
  String _query = '';

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Filtrer par date',
    );
    if (picked != null) {
      setState(() {
        _day = picked;
        _dateFilter = DateFilter.day;
      });
    }
  }

  Future<void> _editNotes(PlantObservation o) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditNotesDialog(
          initial: o.notes,
          subtitle: '${_plantOf(o)} · observation du ${formatLongDay(o.date)}'),
    );
    if (result != null && mounted) {
      await context.read<ObservationStore>().updateNotes(o.id, result);
    }
  }

  Future<void> _delete(PlantObservation o) async {
    final store = context.read<ObservationStore>();
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.lightImpact();
    await store.remove(o.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Observation supprimée'),
      action:
          SnackBarAction(label: 'Annuler', onPressed: () => store.restore(o)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ObservationStore>();
    final items = store.filter(
      categories: _categories,
      dateFilter: _dateFilter,
      day: _day,
      query: _query,
    );
    final total = store.observations.length;
    final hasFilter = _categories.isNotEmpty ||
        _dateFilter != DateFilter.all ||
        _query.isNotEmpty;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: PdTopBar(
        title: 'Historique',
        actions: [
          PdRoundButton(
            key: const Key('export-history'),
            tooltip: 'Exporter (CSV)',
            icon: Icons.ios_share,
            onPressed: items.isEmpty ? null : () => _export(items),
          ),
        ],
      ),
      body: !store.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : total == 0
              ? EmptyState(
                  key: const Key('empty-history'),
                  icon: Icons.description_outlined,
                  title: 'Un carnet à remplir',
                  message:
                      'Vos fiches enregistrées apparaîtront ici.\nCommencez par observer une feuille.',
                  actionLabel: 'Nouvelle observation',
                  onAction: () => context
                      .read<ShellController>()
                      .goTo(ShellController.gallery),
                )
              : RefreshIndicator(
                  // Tirer vers le bas : recharge l'historique depuis le stockage local.
                  onRefresh: () async {
                    HapticFeedback.selectionClick();
                    await store.load();
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    children: [
                      PdHeading(
                        title: 'Carnet de terrain',
                        subtitleKey: const Key('history-count'),
                        subtitle: hasFilter
                            ? '${items.length} sur $total observation${total > 1 ? 's' : ''}'
                            : '$total observation${total > 1 ? 's' : ''} enregistrée${total > 1 ? 's' : ''}',
                      ),
                      const SizedBox(height: 13),
                      TextField(
                        key: const Key('search-field'),
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.search,
                              size: 19, color: scheme.primary),
                          hintText: 'Rechercher dans les notes…',
                          hintStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: scheme.primary),
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 11),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: scheme.primary)),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        PdPill(
                          key: const Key('filter-all'),
                          label: 'Toutes',
                          selected: _categories.isEmpty,
                          onTap: () => setState(_categories.clear),
                        ),
                        for (final c in LeafCategory.values)
                          PdPill(
                            key: Key('filter-${c.name}'),
                            label: c.label,
                            selected: _categories.contains(c),
                            onTap: () => setState(() => _categories.contains(c)
                                ? _categories.remove(c)
                                : _categories.add(c)),
                          ),
                      ]),
                      const SizedBox(height: 6),
                      Wrap(spacing: 4, runSpacing: 6, children: [
                        _datePill('Tout', DateFilter.all),
                        _datePill("Aujourd'hui", DateFilter.today),
                        _datePill('7 jours', DateFilter.last7Days),
                        PdPill(
                          key: const Key('pick-day'),
                          icon: Icons.calendar_today_outlined,
                          label: _dateFilter == DateFilter.day && _day != null
                              ? formatShortDate(_day!)
                              : 'Choisir un jour',
                          selected: _dateFilter == DateFilter.day,
                          onTap: _pickDay,
                        ),
                      ]),
                      const SizedBox(height: 6),
                      if (items.isEmpty)
                        const EmptyState(
                          key: Key('empty-history'),
                          icon: Icons.filter_alt_off_outlined,
                          title: 'Aucun résultat',
                          message:
                              'Aucune observation ne correspond aux filtres.',
                          scrollable: false,
                        )
                      else
                        ..._groupedByDay(items),
                    ],
                  ),
                ),
    );
  }

  Widget _datePill(String label, DateFilter f) => PdPill(
        key: Key('date-${f.name}'),
        label: label,
        selected: _dateFilter == f,
        onTap: () => setState(() => _dateFilter = f),
      );

  /// Insère un en-tête « Aujourd’hui », « Hier » ou la date avant chaque jour.
  List<Widget> _groupedByDay(List<PlantObservation> items) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final out = <Widget>[];
    DateTime? current;
    for (final o in items) {
      final d = DateTime(o.date.year, o.date.month, o.date.day);
      if (d != current) {
        current = d;
        final diff = today.difference(d).inDays;
        final label = diff == 0
            ? 'Aujourd’hui'
            : diff == 1
                ? 'Hier'
                : formatShortDate(d);
        out.add(Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
          child: PdSectionLabel(label),
        ));
      }
      out.add(
          Padding(padding: const EdgeInsets.only(bottom: 10), child: _tile(o)));
    }
    return out;
  }

  String _plantOf(PlantObservation o) =>
      findSample(o.imageId)?.plant ??
      (o.imagePath != null ? 'Photo personnelle' : 'Image ${o.imageId}');

  Future<void> _export(List<PlantObservation> items) async {
    final csv = observationsToCsv(items);
    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: csv));
    } catch (_) {
      copied = false;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Export de ${items.length} observation(s)'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(copied
                  ? 'Le tableau CSV est copié : collez-le dans Excel, Sheets ou un e-mail.'
                  : 'Copie impossible ici : sélectionnez le texte ci-dessous.'),
              const SizedBox(height: 8),
              SelectableText(csv,
                  key: const Key('export-preview'),
                  style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Fermer'))
        ],
      ),
    );
  }

  Widget _tile(PlantObservation o) {
    final sample = findSample(o.imageId);
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: Key('obs-${o.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
            color: scheme.error, borderRadius: BorderRadius.circular(20)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: scheme.onError),
      ),
      onDismissed: (_) => _delete(o),
      child: PdCard(
        onTap: () => _editNotes(o),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LeafImage(
              // Si l'image n'existe plus (catalogue modifié, photo effacée),
              // LeafImage affiche "Image introuvable".
              assetPath: sample?.assetPath,
              filePath: o.imagePath,
              width: 66,
              height: 66,
              borderRadius: BorderRadius.circular(13),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: _plantOf(o),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        if (sample != null)
                          TextSpan(
                              text: '  ${sample.displayName}',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: scheme.onSurfaceVariant)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    CategoryPill(category: o.category),
                    const SizedBox(height: 4),
                    Text(
                        '${formatShortDay(o.date)} · '
                        '${o.mode == AnalysisMode.simulation ? 'Simulation locale' : 'Modèle IA'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5, color: scheme.onSurfaceVariant)),
                  ]),
            ),
            Column(children: [
              PdRoundButton(
                key: Key('edit-${o.id}'),
                size: 34,
                icon: Icons.edit_outlined,
                tooltip: 'Modifier la note',
                background: Theme.of(context).scaffoldBackgroundColor,
                onPressed: () => _editNotes(o),
              ),
              const SizedBox(height: 4),
              PdRoundButton(
                key: Key('delete-${o.id}'),
                size: 34,
                icon: Icons.delete_outline,
                tooltip: 'Supprimer',
                background: Theme.of(context).scaffoldBackgroundColor,
                onPressed: () => _delete(o),
              ),
            ]),
          ]),
          if (o.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('« ${o.notes} »',
                style:
                    TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
          ],
        ]),
      ),
    );
  }
}

/// Boîte de dialogue de modification de note (possède son propre contrôleur,
/// libéré quand la boîte disparaît vraiment, après l'animation).
class _EditNotesDialog extends StatefulWidget {
  final String initial;
  final String subtitle;
  const _EditNotesDialog({required this.initial, required this.subtitle});

  @override
  State<_EditNotesDialog> createState() => _EditNotesDialogState();
}

class _EditNotesDialogState extends State<_EditNotesDialog> {
  static const _max = 300;
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Dialog(
      backgroundColor: pdCardColor(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PdIconBox(icon: Icons.edit_outlined, size: 40, radius: 14),
            const SizedBox(height: 13),
            Text('Modifier la note',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(widget.subtitle,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 13),
            TextField(
              key: const Key('edit-notes-field'),
              controller: _controller,
              maxLines: 4,
              minLines: 3,
              maxLength: _max,
              autofocus: true,
              style: const TextStyle(fontSize: 13.5),
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  Text('$currentLength / $_max caractères',
                      style: TextStyle(
                          fontSize: 11.5, color: scheme.onSurfaceVariant)),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.scaffoldBackgroundColor,
                contentPadding: const EdgeInsets.all(12),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFB9D1B4))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: scheme.primary, width: 1.5)),
              ),
            ),
            const SizedBox(height: 13),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  key: const Key('confirm-edit'),
                  onPressed: () => Navigator.pop(context, _controller.text),
                  child: const Text('Enregistrer'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
