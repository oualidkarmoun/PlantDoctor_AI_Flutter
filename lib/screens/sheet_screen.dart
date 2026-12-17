import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/category_sheets.dart';
import '../models/analysis_result.dart';
import '../models/leaf_sample.dart';
import '../services/observation_store.dart';
import '../services/share_service.dart';
import 'package:flutter/services.dart';

import '../models/leaf_category.dart';
import '../services/shell_controller.dart';
import '../widgets/date_format.dart';
import '../widgets/leaf_image.dart';
import '../widgets/pd_ui.dart';

/// Écran 4 — Fiche (maquette Figma « 13 · Fiche d’observation ») :
/// catégorie, indices visibles, conseils de vérification, limites,
/// note personnelle, puis enregistrement dans l'historique.
class SheetScreen extends StatefulWidget {
  final AnalysisResult result;
  final LeafSample? sample;
  final String? photoPath;
  const SheetScreen(
      {super.key, required this.result, this.sample, this.photoPath});

  @override
  State<SheetScreen> createState() => _SheetScreenState();
}

class _SheetScreenState extends State<SheetScreen> {
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await context.read<ObservationStore>().add(
          imageId: widget.sample?.id ?? 'photo',
          imagePath: widget.photoPath,
          result: widget.result,
          notes: _notes.text,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Observation ajoutée à l'historique")));
    HapticFeedback.mediumImpact();
    // Retour à la structure principale, onglet Historique.
    context.read<ShellController>().goTo(ShellController.history);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String? get _leafName => widget.sample == null
      ? null
      : '${widget.sample!.displayName} · ${widget.sample!.plant}';

  /// Partage la photo, la catégorie et le score (WhatsApp, e-mail…).
  Future<void> _share() async {
    try {
      await ShareService.shareResult(
        result: widget.result,
        photoPath: widget.photoPath,
        assetPath: widget.sample?.assetPath,
        leafName: _leafName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Partage impossible : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final sheet = categorySheets[r.category]!;
    final modelLimits = r.isSimulation
        ? const [
            "Résultat illustratif : la catégorie vient d'une table locale "
                "(image → catégorie), aucun modèle d'IA n'a été exécuté.",
            'Le score affiché est fictif.',
          ]
        : const [
            'Modèle entraîné sur PlantVillage : photos de laboratoire, une feuille '
                'sur fond uni. Les performances baissent sur des photos de terrain.',
            "Seulement 3 catégories : une feuille d'un autre type sera quand même "
                'classée dans l’une des trois.',
            "Le modèle n'a pas été validé par des agronomes.",
          ];

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sample = widget.sample;
    final observed = sample?.visualSigns ?? sheet.visibleSymptoms;
    final title = TextStyle(
        fontSize: 16, fontWeight: FontWeight.w600, color: scheme.onSurface);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4);

    Widget bullet(String text, {Color? color, TextStyle? style}) => Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: 9),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                  color: color ?? r.category.color, shape: BoxShape.circle),
            ),
            Expanded(child: Text(text, style: style ?? muted)),
          ]),
        );

    return Scaffold(
      appBar: PdTopBar(
        title: "Fiche d'observation",
        back: true,
        actions: [
          PdRoundButton(
            icon: Icons.share_outlined,
            tooltip: 'Partager',
            onPressed: _share,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          // En-tête : photo, espèce, date, catégorie
          PdCard(
            child: Row(children: [
              LeafImage(
                  assetPath: sample?.assetPath,
                  filePath: widget.photoPath,
                  width: 70,
                  height: 70,
                  borderRadius: BorderRadius.circular(14)),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${sample == null ? 'PHOTO' : 'FICHE ${sample.id.replaceAll(RegExp(r'[^0-9]'), '')}'}'
                          ' · ${formatShortDate(DateTime.now()).toUpperCase()}',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                              color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(sample?.plant ?? 'Photo personnelle',
                          style: theme.textTheme.headlineSmall?.copyWith(
                              fontSize: 23, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        CategoryPill(category: r.category),
                        PdTag(
                          text: r.isSimulation
                              ? 'SCORE FICTIF ${(r.score * 100).round()} %'
                              : 'CONFIANCE ${(r.score * 100).round()} %',
                          background: scheme.surfaceContainerHigh,
                          foreground: scheme.onSurfaceVariant,
                        ),
                      ]),
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: 11),
          PdCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ce que l’on observe', style: title),
              const SizedBox(height: 2),
              Text(sheet.summary, style: muted),
              for (final o in observed) bullet(o),
            ]),
          ),
          const SizedBox(height: 11),
          PdTintCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pour mieux observer',
                  style: title.copyWith(
                      fontSize: 14, color: scheme.onPrimaryContainer)),
              for (final t in sheet.verificationTips)
                bullet(t,
                    color: scheme.onPrimaryContainer,
                    style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: scheme.onPrimaryContainer)),
            ]),
          ),
          const SizedBox(height: 11),
          PdCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Limites du résultat', style: title.copyWith(fontSize: 14)),
              for (final l in [...modelLimits, ...sheet.limits])
                bullet(l, color: scheme.outline),
            ]),
          ),
          const SizedBox(height: 11),
          PdCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('Note personnelle',
                        style: title.copyWith(fontSize: 14))),
                Icon(Icons.edit_outlined, size: 18, color: scheme.primary),
              ]),
              TextField(
                key: const Key('notes-field'),
                controller: _notes,
                maxLines: 3,
                minLines: 2,
                maxLength: 300,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      'Facultatif. Ex. : feuille du bas, plant n°2, photo du matin',
                  hintStyle: muted,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.only(top: 8, bottom: 4),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 11),
          OutlinedButton.icon(
            key: const Key('share-sheet'),
            icon: const Icon(Icons.share_outlined, size: 19),
            label: const Text('Partager le résultat'),
            onPressed: _share,
          ),
          const SizedBox(height: 11),
          const PdNotice(
              key: Key('sheet-disclaimer'),
              text: "Ce résultat n'est pas un diagnostic phytosanitaire. "
                  'Cette fiche décrit une photo : elle ne détermine ni cause ni traitement.'),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        child: FilledButton.icon(
          key: const Key('save-observation'),
          icon: const Icon(Icons.bookmark_border, size: 19),
          label: const Text('Enregistrer dans l’historique'),
          onPressed: _saving ? null : _save,
        ),
      ),
    );
  }
}
