import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/stockage/app_preferences.dart';
import 'main_navigation_screen.dart';

/// Une étape du guide d'utilisation.
class GuideStep {
  final IconData icon;
  final String title;
  final String intro;
  final List<(IconData, String)> howTo;

  /// Libellé du bouton à toucher dans l'application (mis en évidence).
  final String? buttonLabel;
  const GuideStep(this.icon, this.title, this.intro, this.howTo,
      [this.buttonLabel]);
}

const guideSteps = [
  GuideStep(
      Icons.eco,
      'Bienvenue dans PlantDoctor AI',
      'L’application vous aide à OBSERVER une feuille et à la décrire : feuille saine, taches visibles ou jaunissement.',
      [
        (
          Icons.home_outlined,
          'Accueil : point de départ et dernières observations'
        ),
        (Icons.eco_outlined, 'Galerie : choisir une feuille'),
        (Icons.history, 'Historique : vos observations et vos notes'),
        (Icons.bar_chart, 'Statistiques : le bilan de vos observations'),
      ]),
  GuideStep(
      Icons.photo_library_outlined,
      '1. Choisir une feuille',
      'Ouvrez l’onglet Galerie (barre du bas).',
      [
        (
          Icons.touch_app_outlined,
          'Touchez une image : elle est entourée et cochée'
        ),
        (
          Icons.filter_list,
          'Filtrez par plante (Tomate, Pommier…) avec les pastilles'
        ),
        (
          Icons.add_a_photo_outlined,
          'Sur téléphone : « Analyser ma photo » ouvre l’appareil photo'
        ),
        (Icons.block, 'Sans image sélectionnée, le bouton reste grisé'),
      ],
      "Analyser l'image"),
  GuideStep(
      Icons.center_focus_strong_outlined,
      '2. Lancer l’analyse',
      'Choisissez le mode, puis lancez.',
      [
        (
          Icons.science_outlined,
          'Simulation : résultat illustratif, score fictif'
        ),
        (Icons.memory, 'Modèle IA : vrai réseau de neurones sur le téléphone'),
        (
          Icons.speed,
          'La jauge affiche le score ; le résultat est toujours étiqueté'
        ),
      ],
      "Lancer l'analyse"),
  GuideStep(
      Icons.article_outlined,
      '3. Lire la fiche',
      'Touchez « Voir la fiche » sous le résultat.',
      [
        (Icons.visibility_outlined, 'Symptômes visibles de la catégorie'),
        (Icons.warning_amber_outlined, 'Limites du résultat'),
        (
          Icons.fact_check_outlined,
          'Conseils de vérification (éclairage, plusieurs feuilles…)'
        ),
        (Icons.edit_note, 'Ajoutez un commentaire si vous voulez'),
      ],
      "Ajouter à l'historique"),
  GuideStep(Icons.history, '4. Suivre vos observations',
      'Tout est enregistré sur le téléphone.', [
    (
      Icons.filter_alt_outlined,
      'Filtrez par catégorie et par date, cherchez dans les notes'
    ),
    (Icons.edit_outlined, 'Touchez une observation pour modifier sa note'),
    (
      Icons.swipe_left_outlined,
      'Glissez vers la gauche ou touchez la corbeille pour supprimer'
    ),
    (Icons.ios_share, 'Exportez la liste en CSV'),
  ]),
];

/// Guide d'utilisation : affiché au démarrage (après l'écran de lancement)
/// et accessible depuis l'Accueil. Dernière page : avertissement à accepter.
class OnboardingScreen extends StatefulWidget {
  /// true quand le guide est ouvert depuis l'Accueil (retour à l'app à la fin).
  final bool replay;
  const OnboardingScreen({super.key, this.replay = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  late bool _accepted = context.read<AppPreferences>().onboardingDone;

  int get _lastPage => guideSteps.length; // page de l'avertissement

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) => _controller.animateToPage(page,
      duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await context.read<AppPreferences>().completeOnboarding();
    if (!mounted) return;
    if (widget.replay) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
    }
  }

  /// « Passer » : si l'avertissement a déjà été accepté, on entre directement ;
  /// sinon on saute à la page de l'avertissement.
  void _skip() => _accepted ? _finish() : _goTo(_lastPage);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final last = _page == _lastPage;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Guide d’utilisation',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: scheme.primary)),
                  ),
                  if (!last)
                    TextButton(
                        key: const Key('onboarding-skip'),
                        onPressed: _skip,
                        child: const Text('Passer')),
                  if (last) const SizedBox(height: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  for (final s in guideSteps) _StepPage(step: s),
                  _DisclaimerPage(
                      accepted: _accepted,
                      onChanged: (v) => setState(() => _accepted = v)),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i <= _lastPage; i++)
                  GestureDetector(
                    onTap: () => _goTo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.all(4),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color:
                            i == _page ? scheme.primary : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_page > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: OutlinedButton(
                        onPressed: () => _goTo(_page - 1),
                        child: const Icon(Icons.arrow_back),
                      ),
                    ),
                  Expanded(
                    child: last
                        ? FilledButton(
                            key: const Key('onboarding-start'),
                            onPressed: _accepted ? _finish : null,
                            child:
                                Text(widget.replay ? 'Terminer' : 'Commencer'),
                          )
                        : FilledButton(
                            key: const Key('onboarding-next'),
                            onPressed: () => _goTo(_page + 1),
                            child: const Text('Suivant'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final GuideStep step;
  const _StepPage({required this.step});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                    colors: [Color(0xFF1E5631), Color(0xFF4E8B3A)]),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF1E5631).withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8)),
                ],
              ),
              child: Icon(step.icon, size: 42, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Text(step.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(step.intro,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          for (final (icon, text) in step.howTo)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10)),
                    child:
                        Icon(icon, size: 18, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(text))),
                ],
              ),
            ),
          if (step.buttonLabel != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.touch_app, color: scheme.tertiary),
              const SizedBox(width: 8),
              Text('Puis touchez :', style: theme.textTheme.labelLarge),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(step.buttonLabel!,
                      style: TextStyle(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _DisclaimerPage extends StatelessWidget {
  final bool accepted;
  final ValueChanged<bool> onChanged;
  const _DisclaimerPage({required this.accepted, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const SizedBox(height: 8),
          CircleAvatar(
            radius: 48,
            backgroundColor: scheme.primaryContainer,
            child: Icon(Icons.health_and_safety_outlined,
                size: 48, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 24),
          Text('Avant de commencer',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          const Text(
            '• PlantDoctor AI est une démonstration pédagogique.\n'
            '• Les résultats sont descriptifs : ce n’est pas un diagnostic phytosanitaire.\n'
            '• L’application ne donne aucun traitement.\n'
            '• Pour une décision agricole, demandez l’avis d’une personne qualifiée.',
            style: TextStyle(height: 1.6),
          ),
          const SizedBox(height: 16),
          CheckboxListTile(
            key: const Key('onboarding-accept'),
            value: accepted,
            onChanged: (v) => onChanged(v ?? false),
            title: const Text('J’ai compris'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
    );
  }
}
