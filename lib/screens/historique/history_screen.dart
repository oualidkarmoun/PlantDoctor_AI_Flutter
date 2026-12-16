import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/history_statistics.dart';
import '../../data/leaf_catalog.dart';
import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';
import '../../models/plant_observation.dart';
import '../../services/stockage/observation_store.dart';
import '../../services/navigation/bottom_tab_controller.dart';
import '../../widgets/commun/date_formatter.dart';
import '../../widgets/commun/empty_state.dart';
import '../../widgets/feuille/leaf_image.dart';

/// Écran 5 — Historique : observations avec date, image, catégorie et notes.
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
      builder: (_) => _EditNotesDialog(initial: o.notes),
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
    final hasFilter = _categories.isNotEmpty ||
        _dateFilter != DateFilter.all ||
        _query.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          IconButton(
            key: const Key('export-history'),
            tooltip: 'Exporter (CSV)',
            icon: const Icon(Icons.ios_share),
            onPressed: items.isEmpty ? null : () => _export(items),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              key: const Key('search-field'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Rechercher dans les notes',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                for (final c in LeafCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      key: Key('filter-${c.name}'),
                      avatar: Icon(c.icon, size: 16, color: c.color),
                      label: Text(c.label),
                      selected: _categories.contains(c),
                      onSelected: (on) => setState(() =>
                          on ? _categories.add(c) : _categories.remove(c)),
                    ),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _dateChip('Toutes dates', DateFilter.all),
                _dateChip("Aujourd'hui", DateFilter.today),
                _dateChip('7 derniers jours', DateFilter.last7Days),
                ActionChip(
                  key: const Key('pick-day'),
                  avatar: const Icon(Icons.calendar_today, size: 16),
                  label: Text(_dateFilter == DateFilter.day && _day != null
                      ? formatDay(_day!)
                      : 'Choisir un jour'),
                  onPressed: _pickDay,
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: !store.isLoaded
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? EmptyState(
                        key: const Key('empty-history'),
                        icon: hasFilter
                            ? Icons.filter_alt_off_outlined
                            : Icons.eco_outlined,
                        title: hasFilter
                            ? 'Aucun résultat'
                            : 'Pas encore d’observation',
                        message: hasFilter
                            ? 'Aucune observation ne correspond aux filtres.'
                            : 'Analysez une feuille depuis la galerie : elle apparaîtra ici.',
                        actionLabel: hasFilter ? null : 'Nouvelle observation',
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
                          children: _groupedByDay(items),
                        ),
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
                '${items.length} / ${store.observations.length} observation(s)',
                key: const Key('history-count'),
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  /// Insère un en-tête "Aujourd'hui", "Hier" ou la date avant chaque jour.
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
            ? "Aujourd'hui"
            : diff == 1
                ? 'Hier'
                : formatDay(d);
        out.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.primary)),
        ));
      }
      out.add(_tile(o));
    }
    return out;
  }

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

  Widget _dateChip(String label, DateFilter f) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(label),
          selected: _dateFilter == f,
          onSelected: (_) => setState(() => _dateFilter = f),
        ),
      );

  Widget _tile(PlantObservation o) {
    final sample = findSample(o.imageId);
    final title = sample?.displayName ??
        (o.imagePath != null ? 'Photo personnelle' : 'Image ${o.imageId}');
    return Dismissible(
      key: Key('obs-${o.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => _delete(o),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: ListTile(
          leading: LeafImage(
            // Si l'image n'existe plus (catalogue modifié, photo effacée),
            // LeafImage affiche "Image introuvable".
            assetPath: sample?.assetPath,
            filePath: o.imagePath,
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(8),
          ),
          title: Row(
            children: [
              Icon(o.category.icon, size: 16, color: o.category.color),
              const SizedBox(width: 4),
              Flexible(
                  child: Text('${o.category.label} · $title',
                      overflow: TextOverflow.ellipsis)),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${formatDateTime(o.date)} · ${o.mode == AnalysisMode.simulation ? 'simulation' : 'modèle'} '
                  '${(o.score * 100).round()} %'),
              Text(o.notes.isEmpty ? 'Pas de note' : o.notes,
                  style: TextStyle(
                      fontStyle: o.notes.isEmpty
                          ? FontStyle.italic
                          : FontStyle.normal)),
            ],
          ),
          isThreeLine: true,
          onTap: () => _editNotes(o),
          trailing: IconButton(
            key: Key('delete-${o.id}'),
            tooltip: 'Supprimer',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(o),
          ),
        ),
      ),
    );
  }
}

/// Boîte de dialogue de modification de note (possède son propre contrôleur,
/// libéré quand la boîte disparaît vraiment, après l'animation).
class _EditNotesDialog extends StatefulWidget {
  final String initial;
  const _EditNotesDialog({required this.initial});

  @override
  State<_EditNotesDialog> createState() => _EditNotesDialogState();
}

class _EditNotesDialogState extends State<_EditNotesDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Modifier la note'),
      content: TextField(
        key: const Key('edit-notes-field'),
        controller: _controller,
        maxLines: 3,
        maxLength: 300,
        autofocus: true,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler')),
        FilledButton(
          key: const Key('confirm-edit'),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
