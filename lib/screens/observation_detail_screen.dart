import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/plant_observation.dart';
import '../services/observation_store.dart';
import '../widgets/analysis_widgets.dart';
import '../widgets/date_format.dart';
import '../widgets/edit_notes_dialog.dart';
import '../widgets/leaf_image.dart';
import '../widgets/pd_ui.dart';
import 'pdf_preview_screen.dart';

/// Détail d'une observation de l'historique : photo, analyse complète,
/// fiche descriptive, note, export PDF et suppression.
class ObservationDetailScreen extends StatelessWidget {
  final String observationId;
  const ObservationDetailScreen({super.key, required this.observationId});

  Future<void> _editNotes(BuildContext context, PlantObservation o) async {
    final store = context.read<ObservationStore>();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => EditNotesDialog(
          initial: o.notes,
          subtitle: 'Observation du ${formatLongDay(o.date)}'),
    );
    if (result != null) await store.updateNotes(o.id, result);
  }

  Future<void> _delete(BuildContext context, PlantObservation o) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette observation ?'),
        content: const Text(
            'Elle sera retirée de l’historique. Vous pourrez annuler juste après.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
            key: const Key('confirm-delete'),
            style: FilledButton.styleFrom(
                backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final store = context.read<ObservationStore>();
    final messenger = ScaffoldMessenger.of(context);
    HapticFeedback.lightImpact();
    Navigator.pop(context);
    await store.remove(o.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Observation supprimée'),
      action:
          SnackBarAction(label: 'Annuler', onPressed: () => store.restore(o)),
    ));
  }

  void _openPdf(BuildContext context, PlantObservation o) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PdfPreviewScreen(observation: o)),
      );

  @override
  Widget build(BuildContext context) {
    final o = context.watch<ObservationStore>().byId(observationId);
    if (o == null) {
      return const Scaffold(
        appBar: PdTopBar(title: 'Observation', back: true),
        body: Center(child: Text('Cette observation n’existe plus.')),
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = o.toResult();

    return Scaffold(
      appBar: PdTopBar(
        title: 'Détail de l’observation',
        back: true,
        actions: [
          PdRoundButton(
            key: const Key('detail-pdf'),
            icon: Icons.picture_as_pdf_outlined,
            tooltip: 'Exporter en PDF',
            onPressed: () => _openPdf(context, o),
          ),
        ],
      ),
      body: ListView(
        key: const Key('observation-detail'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          SizedBox(
            height: 270,
            child: Stack(fit: StackFit.expand, children: [
              Hero(
                tag: 'obs-photo-${o.id}',
                child: LeafImage(
                    filePath: o.imagePath,
                    borderRadius: BorderRadius.circular(24)),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: PdTag(
                  text: formatShortDate(o.date).toUpperCase(),
                  icon: Icons.calendar_today_rounded,
                  background: scheme.primaryContainer,
                  foreground: scheme.onPrimaryContainer,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          ResultHeaderCard(
            result: result,
            overline: 'ANALYSE DU ${formatDateTime(o.date).toUpperCase()}',
          ),
          const SizedBox(height: 11),
          if (ProbabilityCard.showsSymptomCard(result)) ...[
            ProbabilityCard(result: result),
            const SizedBox(height: 11),
          ],
          if (o.probabilities.isEmpty)
            PdCard(
              child: Row(children: [
                Icon(Icons.info_outline, size: 18, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'Détail par catégorie non disponible pour cette observation (enregistrée avec une ancienne version).',
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant)),
                ),
              ]),
            ),
          const SizedBox(height: 11),
          PdCard(
            padding: const EdgeInsets.all(16),
            onTap: () => _editNotes(context, o),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.sticky_note_2_outlined,
                      size: 18, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Note personnelle',
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface)),
                  ),
                  Icon(Icons.edit_outlined, size: 18, color: scheme.primary),
                ]),
                const SizedBox(height: 8),
                Text(
                  o.notes.isEmpty
                      ? 'Aucune note. Touchez pour en ajouter une.'
                      : o.notes,
                  key: const Key('detail-notes'),
                  style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: o.notes.isEmpty
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          CategorySheetSections(category: o.category),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('detail-delete'),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.delete_outline, size: 19),
            label: const Text('Supprimer l’observation'),
            onPressed: () => _delete(context, o),
          ),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        child: FilledButton.icon(
          key: const Key('download-pdf'),
          icon: const Icon(Icons.download_rounded, size: 20),
          label: const Text('Télécharger en PDF'),
          onPressed: () => _openPdf(context, o),
        ),
      ),
    );
  }
}
