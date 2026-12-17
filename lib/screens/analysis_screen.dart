import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/category_sheets.dart';
import '../data/simulation_rules.dart';
import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../models/leaf_sample.dart';
import '../services/analysis_settings.dart';
import '../services/leaf_classifier.dart';
import '../services/reminder_service.dart';
import '../services/vibration_service.dart';
import '../theme/app_theme.dart';
import '../widgets/leaf_image.dart';
import '../widgets/mode_selector.dart';
import '../widgets/pd_ui.dart';
import 'sheet_screen.dart';

/// Durée du chargement en mode simulation. Modifiable dans les tests.
Duration simulationDelay = const Duration(milliseconds: 1200);

/// Écran 3 — Analyse (maquettes Figma « 10 · Analyse en cours »,
/// « 11 · Résultat — simulation » et « 12 · Résultat — modèle IA »).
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

  void _resetResult(AnalysisMode _) => setState(() {
        _result = null;
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    if (!_hasImage) {
      return const Scaffold(
        appBar: PdTopBar(title: 'Analyse', back: true),
        body: Center(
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
    final mode = context.watch<AnalysisSettings>().mode;

    if (_loading) {
      return Scaffold(
        appBar: const PdTopBar(title: 'Analyse en cours', back: true),
        body: _LoadingView(
            key: const Key('loading'),
            sample: widget.sample,
            photoPath: widget.photoPath),
      );
    }

    return Scaffold(
      appBar: const PdTopBar(title: 'Observation', back: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          _PhotoHeader(
              sample: widget.sample,
              photoPath: widget.photoPath,
              mode: result?.mode ?? mode),
          const SizedBox(height: 11),
          if (result == null) ...[
            PdCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_originLabel(widget.sample), style: _overline(context)),
                  const SizedBox(height: 6),
                  Text('Prêt pour l’analyse',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                      'Choisissez le mode, puis lancez l’analyse de la feuille.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  ModeSelector(onChanged: _resetResult),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 11),
              PdCard(
                key: const Key('analysis-error'),
                color: Theme.of(context).colorScheme.errorContainer,
                shadow: false,
                child: Row(children: [
                  Icon(Icons.info_outline,
                      color: Theme.of(context).colorScheme.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer))),
                ]),
              ),
            ],
            const SizedBox(height: 11),
            const PdNotice(
                text:
                    'Observation illustrative, pas un diagnostic phytosanitaire.'),
          ] else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _ResultView(
                  key: ValueKey(result),
                  result: result,
                  sample: widget.sample,
                  onRerun: _run),
            ),
        ],
      ),
      bottomNavigationBar: PdBottomAction(
        child: result == null
            ? FilledButton.icon(
                key: const Key('run-analysis'),
                onPressed: _run,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text("Lancer l'analyse"),
              )
            : FilledButton.icon(
                key: const Key('open-sheet'),
                icon: const Icon(Icons.description_outlined, size: 19),
                label: const Text('Lire la fiche d’observation'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SheetScreen(
                          result: result,
                          sample: widget.sample,
                          photoPath: widget.photoPath)),
                ),
              ),
      ),
    );
  }
}

String _originLabel(LeafSample? s) => s == null
    ? 'PHOTO PERSONNELLE'
    : '${s.plant} · ${s.displayName}'.toUpperCase();

TextStyle _overline(BuildContext context) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    color: Theme.of(context).colorScheme.onSurfaceVariant);

/// Photo analysée (230 px, coins 22) avec l'étiquette du mode.
class _PhotoHeader extends StatelessWidget {
  final LeafSample? sample;
  final String? photoPath;
  final AnalysisMode mode;
  const _PhotoHeader({this.sample, this.photoPath, required this.mode});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sim = mode == AnalysisMode.simulation;
    return SizedBox(
      height: 230,
      child: Stack(fit: StackFit.expand, children: [
        Hero(
          tag: 'leaf-${sample?.id ?? photoPath}',
          child: LeafImage(
              assetPath: sample?.assetPath,
              filePath: photoPath,
              borderRadius: BorderRadius.circular(22)),
        ),
        Positioned(
          left: 12,
          top: 12,
          child: PdTag(
            text: sim ? 'SIMULATION LOCALE' : 'MODÈLE IA',
            background:
                sim ? scheme.tertiaryContainer : scheme.primaryContainer,
            foreground:
                sim ? scheme.onTertiaryContainer : scheme.onPrimaryContainer,
          ),
        ),
      ]),
    );
  }
}

/// « Analyse en cours… » : photo avec ligne de balayage, progression.
class _LoadingView extends StatefulWidget {
  final LeafSample? sample;
  final String? photoPath;
  const _LoadingView({super.key, this.sample, this.photoPath});

  @override
  State<_LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<_LoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(children: [
        SizedBox(
          width: 242,
          height: 242,
          child: Stack(children: [
            Positioned.fill(
              child: LeafImage(
                  assetPath: widget.sample?.assetPath,
                  filePath: widget.photoPath,
                  borderRadius: BorderRadius.circular(40)),
            ),
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Positioned(
                left: 17,
                right: 17,
                top: 20 + 200 * _c.value,
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7F6A3),
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: const [
                      BoxShadow(color: Color(0xAAD7F6A3), blurRadius: 12)
                    ],
                  ),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        PdTag(
            text: 'VISION PAR ORDINATEUR',
            background: scheme.primaryContainer,
            foreground: scheme.onPrimaryContainer),
        const SizedBox(height: 18),
        Text('Analyse en cours…',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(
            'Nous relevons les formes, les couleurs\net les contrastes de la feuille.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontSize: 13, color: scheme.onSurfaceVariant)),
        const SizedBox(height: 18),
        SizedBox(
          width: 246,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                minHeight: 7,
                color: AppColors.leaf,
                backgroundColor: scheme.outlineVariant),
          ),
        ),
        const SizedBox(height: 18),
        Text('Repérage des indices visuels',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: scheme.primary)),
      ]),
    );
  }
}

/// Résultat : résumé, score (fictif ou du modèle), rappel pédagogique.
class _ResultView extends StatelessWidget {
  final AnalysisResult result;
  final LeafSample? sample;
  final VoidCallback onRerun;
  const _ResultView(
      {super.key, required this.result, this.sample, required this.onRerun});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final match = result.matchesLocalData;
    final c = result.category;
    final dark = theme.brightness == Brightness.dark;
    final probs = [...LeafCategory.values]..sort((a, b) =>
        (result.probabilities[b] ?? 0).compareTo(result.probabilities[a] ?? 0));
    final small = TextStyle(fontSize: 12.5, color: scheme.onPrimaryContainer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PdCard(
          key: const Key('result-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(_originLabel(sample), style: _overline(context)),
                    CategoryPill(
                        category: c,
                        text: result.isSimulation
                            ? '${c.label} (simulation)'
                            : c.label),
                  ]),
              const SizedBox(height: 8),
              Text(c.label,
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: dark
                          ? Color.lerp(c.color, Colors.white, 0.35)
                          : c.strong)),
              const SizedBox(height: 4),
              Text(categorySheets[c]!.summary,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: 11),
        PdTintCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: result.isSimulation
                ? [
                    Text('Un exemple préétabli',
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer)),
                    const SizedBox(height: 4),
                    Text(
                        'La simulation illustre la lecture d’un résultat. '
                        'Aucun modèle IA n’a été exécuté.',
                        style: small),
                    const SizedBox(height: 12),
                    PdScoreRow(
                        label: 'Score fictif (simulation)',
                        value: result.score),
                  ]
                : [
                    Text('Confiance du modèle', style: small),
                    const SizedBox(height: 8),
                    for (final p in probs) ...[
                      PdScoreRow(
                          label: p.label, value: result.probabilities[p] ?? 0),
                      const SizedBox(height: 10),
                    ],
                    if (match != null)
                      Text(
                        match
                            ? '✓ Concorde avec les données locales de l’image (${sample!.simulatedCategory.label}).'
                            : '✗ Ne concorde pas avec les données locales (attendu : ${sample!.simulatedCategory.label}).',
                        key: const Key('validation-text'),
                        style: small.copyWith(
                            color: match ? null : scheme.error,
                            fontWeight: match ? null : FontWeight.w600),
                      ),
                    if (result.inferenceTime != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                            'Temps d’inférence sur l’appareil : ${result.inferenceTime!.inMilliseconds} ms',
                            style: small.copyWith(fontSize: 11.5)),
                      ),
                  ],
          ),
        ),
        if (result.isLowConfidence) ...[
          const SizedBox(height: 11),
          const PdNotice(
              icon: Icons.warning_amber_rounded,
              text: 'Confiance faible : le résultat est peu fiable.'),
        ],
        const SizedBox(height: 11),
        PdNotice(
            text: 'Résultat : ${result.mode.badge}. '
                'Pas un diagnostic phytosanitaire.'),
        const SizedBox(height: 4),
        Align(
          child: TextButton.icon(
            key: const Key('rerun-analysis'),
            onPressed: onRerun,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Relancer l’analyse'),
          ),
        ),
      ],
    );
  }
}
