import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/simulation_rules.dart';
import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';
import '../../models/leaf_sample.dart';
import '../../services/ia/analysis_mode_settings.dart';
import '../../services/appareil/reminder_service.dart';
import '../../services/appareil/vibration_service.dart';
import '../../services/ia/leaf_classifier.dart';
import '../../widgets/feuille/category_chip.dart';
import '../../widgets/feuille/leaf_image.dart';
import '../../widgets/commun/analysis_mode_banner.dart';
import '../../widgets/score/score_bar.dart';
import '../../widgets/score/score_gauge.dart';
import '../../widgets/commun/loading_skeleton.dart';
import 'observation_sheet_screen.dart';

/// Durée du chargement en mode simulation. Modifiable dans les tests.
Duration simulationDelay = const Duration(milliseconds: 1200);

/// Écran 3 — Analyse : aperçu, indicateur de chargement, résultat.
class AnalysisScreen extends StatefulWidget {
  final LeafSample? sample;
  final String? photoPath;
  const AnalysisScreen({super.key, this.sample, this.photoPath});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool _loading = false;
  AnalysisResult? _result;
  String? _error;

  bool get _hasImage => widget.sample != null || widget.photoPath != null;

  Future<Uint8List> _imageBytes() async {
    if (widget.photoPath != null) {
      return File(widget.photoPath!).readAsBytes(); // jamais appelé sur le web
    }
    final data = await rootBundle.load(widget.sample!.assetPath);
    return data.buffer.asUint8List();
  }

  Future<void> _run() async {
    if (!_hasImage) return;
    final mode = context.read<AnalysisSettings>().mode;
    final classifier = context.read<LeafClassifier>();
    HapticFeedback.lightImpact();
    setState(() {
      _loading = true;
      _result = null;
      _error = null;
    });
    try {
      AnalysisResult result;
      if (mode == AnalysisMode.simulation) {
        if (widget.sample == null) {
          throw StateError(
              'La simulation locale ne connaît que les images du catalogue. '
              'Passez en mode « Modèle réel » pour analyser une photo.');
        }
        await Future.delayed(simulationDelay);
        result = simulateAnalysis(widget.sample!);
      } else {
        await classifier.load();
        final out = await classifier.classify(await _imageBytes());
        result =
            resultFromModel(out, expected: widget.sample?.simulatedCategory);
      }
      if (!mounted) return;
      setState(() => _result = result);
      // Courte vibration à l'affichage du résultat.
      unawaited(VibrationService.resultShown());
      // Taches / jaunissement : rappel dans 3 jours pour revérifier.
      unawaited(ReminderService.scheduleIfNeeded(
        result: result,
        imageKey: widget.sample?.id ?? widget.photoPath!,
        leafName: widget.sample == null
            ? null
            : '${widget.sample!.displayName} · ${widget.sample!.plant}',
      ));
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() => _error = e is StateError ? e.message : '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AnalysisSettings>();
    if (!_hasImage) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analyse')),
        body: const Center(
          key: Key('no-selection'),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
                "Aucune image sélectionnée.\nRetournez à la galerie pour choisir une feuille.",
                textAlign: TextAlign.center),
          ),
        ),
      );
    }
    final result = _result;
    final title = widget.sample != null
        ? '${widget.sample!.displayName} · ${widget.sample!.plant}'
        : 'Photo personnelle';
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF1E5631),
            title: const Text('Analyse', style: TextStyle(color: Colors.white)),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'leaf-${widget.sample?.id ?? widget.photoPath}',
                    child: LeafImage(
                      assetPath: widget.sample?.assetPath,
                      filePath: widget.photoPath,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66000000),
                          Colors.transparent,
                          Color(0xAA000000)
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 18,
                    right: 20,
                    child: Text(title,
                        style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<AnalysisMode>(
                    segments: const [
                      ButtonSegment(
                          value: AnalysisMode.simulation,
                          label: Text('Simulation')),
                      ButtonSegment(
                          value: AnalysisMode.model, label: Text('Modèle IA')),
                    ],
                    selected: {settings.mode},
                    onSelectionChanged: _loading
                        ? null
                        : (s) {
                            HapticFeedback.selectionClick();
                            settings.mode = s.first;
                            setState(() {
                              _result = null;
                              _error = null;
                            });
                          },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('run-analysis'),
                    onPressed: _loading ? null : _run,
                    icon: Icon(result == null
                        ? Icons.play_arrow_rounded
                        : Icons.refresh),
                    label:
                        Text(result == null ? "Lancer l'analyse" : 'Relancer'),
                  ),
                  const SizedBox(height: 16),
                  if (_loading) const ResultSkeleton(key: Key('loading')),
                  if (_error != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(_error!),
                      ),
                    ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(
                                begin: const Offset(0, 0.06), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: result == null
                        ? const SizedBox.shrink()
                        : _ResultCard(
                            key: ValueKey(result),
                            result: result,
                            sample: widget.sample,
                            photoPath: widget.photoPath),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final AnalysisResult result;
  final LeafSample? sample;
  final String? photoPath;
  const _ResultCard(
      {super.key, required this.result, this.sample, this.photoPath});

  @override
  Widget build(BuildContext context) {
    final match = result.matchesLocalData;
    final theme = Theme.of(context);
    return Card(
      key: const Key('result-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ModeBanner(mode: result.mode),
            const SizedBox(height: 16),
            Row(
              children: [
                ScoreGauge(
                  value: result.score,
                  color: result.category.color,
                  caption: result.isSimulation ? 'score fictif' : 'confiance',
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Catégorie observée',
                          style: theme.textTheme.labelMedium),
                      const SizedBox(height: 4),
                      CategoryChip(
                          category: result.category,
                          simulated: result.isSimulation),
                      const SizedBox(height: 6),
                      Text(
                        result.isSimulation
                            ? 'Score fictif (simulation)'
                            : 'Confiance du modèle',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!result.isSimulation) ...[
              const SizedBox(height: 16),
              Text('Probabilités par catégorie',
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              for (final c in LeafCategory.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ScoreBar(
                      label: c.label,
                      value: result.probabilities[c] ?? 0,
                      color: c.color),
                ),
              if (result.inferenceTime != null)
                Text(
                    'Temps d’inférence sur l’appareil : ${result.inferenceTime!.inMilliseconds} ms',
                    style: theme.textTheme.bodySmall),
              if (result.isLowConfidence)
                const _Notice(
                    icon: Icons.warning_amber_rounded,
                    color: Colors.orange,
                    text: 'Confiance faible : le résultat est peu fiable.'),
              if (match != null)
                _Notice(
                  key: const Key('validation-text'),
                  icon: match
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                  color: match ? Colors.green : Colors.red,
                  text: match
                      ? 'Concorde avec la catégorie des données locales (${sample!.simulatedCategory.label}).'
                      : 'Ne concorde pas avec les données locales (attendu : ${sample!.simulatedCategory.label}).',
                ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const Key('open-sheet'),
                icon: const Icon(Icons.article_outlined),
                label: const Text('Voir la fiche'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SheetScreen(
                          result: result,
                          sample: sample,
                          photoPath: photoPath)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _Notice(
      {super.key, required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 6),
          Expanded(
              child: Text(text,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600))),
        ]),
      );
}
