import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/category_sheet_contents.dart';
import '../../models/analysis_result.dart';
import '../../models/leaf_sample.dart';
import '../../services/appareil/share_service.dart';
import '../../services/stockage/observation_store.dart';
import '../../widgets/feuille/leaf_image.dart';
import '../../widgets/commun/analysis_mode_banner.dart';
import '../../widgets/commun/sheet_section_card.dart';
import 'package:flutter/services.dart';

import '../../models/leaf_category.dart';
import '../../services/navigation/bottom_tab_controller.dart';

/// Écran 4 — Fiche : catégorie, symptômes visibles, limites, conseils de
/// vérification, puis ajout à l'historique avec une note facultative.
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

    return Scaffold(
      appBar: AppBar(
        title: const Text("Fiche d'observation"),
        actions: [
          IconButton(
            tooltip: 'Partager',
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  r.category.color,
                  r.category.color.withValues(alpha: 0.75)
                ],
              ),
            ),
            child: Row(
              children: [
                LeafImage(
                    assetPath: widget.sample?.assetPath,
                    filePath: widget.photoPath,
                    width: 92,
                    height: 92,
                    borderRadius: BorderRadius.circular(18)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(r.category.icon, color: Colors.white, size: 20),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            r.isSimulation
                                ? '${r.category.label} (simulation)'
                                : r.category.label,
                            style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        '${r.isSimulation ? 'Score fictif' : 'Confiance'} : ${(r.score * 100).round()} %',
                        style: const TextStyle(color: Colors.white),
                      ),
                      if (widget.sample != null)
                        Text(
                            '${widget.sample!.displayName} · ${widget.sample!.plant}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ModeBanner(mode: r.mode),
          const SizedBox(height: 8),
          Text(sheet.summary, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SectionCard(
            title: 'Symptômes visibles (catégorie)',
            icon: Icons.visibility_outlined,
            items: sheet.visibleSymptoms,
          ),
          if (widget.sample != null)
            SectionCard(
              title: 'Signes notés sur ${widget.sample!.displayName}',
              icon: Icons.edit_note,
              items: widget.sample!.visualSigns,
            ),
          SectionCard(
            title: 'Limites',
            icon: Icons.warning_amber_outlined,
            items: [...modelLimits, ...sheet.limits],
          ),
          SectionCard(
            title: 'Conseils de vérification',
            icon: Icons.fact_check_outlined,
            items: sheet.verificationTips,
          ),
          const DisclaimerCard(),
          const SizedBox(height: 16),
          TextField(
            key: const Key('notes-field'),
            controller: _notes,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Commentaire (facultatif)',
              hintText: 'Ex. : feuille du bas, plant n°2, photo prise le matin',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('share-sheet'),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Partager le résultat'),
            onPressed: _share,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('save-observation'),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text("Ajouter à l'historique"),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
