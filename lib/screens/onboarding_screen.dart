import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/app_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/pd_ui.dart';
import 'app_shell.dart';

/// Une étape du guide d'utilisation (maquettes Figma « 01 » à « 05 »).
class GuideStep {
  final String image;
  final String plate;
  final String title;
  final String intro;

  /// Gestes concrets dans l'application (affichés sous le texte).
  final List<(IconData, String)> howTo;
  const GuideStep(this.image, this.plate, this.title, this.intro,
      [this.howTo = const []]);
}

const guideSteps = [
  GuideStep(
    'assets/images/cover_tomate.jpg',
    '01 / EXPLORER',
    'Regardez les feuilles autrement',
    'Un carnet botanique pour explorer les feuilles avec la vision par ordinateur.',
  ),
  GuideStep(
    'assets/images/guide_choisir.jpg',
    '02 / CHOISIR',
    'Choisissez une feuille',
    'Parcourez les exemples de la galerie ou prenez votre propre photo.',
    [
      (
        Icons.photo_camera_outlined,
        'Bouton caméra : au centre de la barre du bas'
      )
    ],
  ),
  GuideStep(
    'assets/images/guide_comparer.jpg',
    '03 / COMPARER',
    'Lancez l’analyse',
    'Testez une simulation locale ou comparez les indices proposés par le modèle IA.',
    [(Icons.label_outline, 'Chaque résultat indique son mode')],
  ),
  GuideStep(
    'assets/images/cover_tomate.jpg',
    '04 / OBSERVER',
    'Lisez les indices visibles',
    'Repérez les couleurs, les taches et les zones à observer, sans interpréter leur cause.',
  ),
  GuideStep(
    'assets/images/guide_conserver.jpg',
    '05 / CONSERVER',
    'Créez votre carnet de terrain',
    'Enregistrez vos fiches, ajoutez des notes et retrouvez vos observations.',
    [
      (
        Icons.swipe_left_outlined,
        'Glissez une fiche vers la gauche pour la supprimer'
      )
    ],
  ),
];

/// Guide d'utilisation : affiché au démarrage (après l'écran de lancement)
/// et accessible depuis l'Accueil. Dernière page : avertissement à accepter
/// (maquette « 06 · Avant de commencer »).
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

  Widget _acceptBox(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: pdCardColor(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('onboarding-accept'),
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _accepted = !_accepted);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Semantics(
              checked: _accepted,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: _accepted ? scheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                      color:
                          _accepted ? scheme.primary : const Color(0xFF57715E),
                      width: 1.4),
                ),
                child: _accepted
                    ? Icon(Icons.check, size: 16, color: scheme.onPrimary)
                    : null,
              ),
            ),
            const SizedBox(width: 11),
            const Text('J’ai compris',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final last = _page == _lastPage;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: last
                    ? Row(children: [
                        PdRoundButton(
                            icon: Icons.arrow_back,
                            tooltip: 'Étape précédente',
                            onPressed: () => _goTo(_lastPage - 1)),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Avant de commencer',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600)),
                        ),
                      ])
                    : Row(children: [
                        const PdLogo(size: 26),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('PLANTDOCTOR AI',
                              style: TextStyle(
                                  fontSize: 12,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary)),
                        ),
                        Material(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(15),
                          child: InkWell(
                            key: const Key('onboarding-skip'),
                            borderRadius: BorderRadius.circular(15),
                            onTap: _skip,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              child: Text('Passer',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: scheme.onPrimaryContainer)),
                            ),
                          ),
                        ),
                      ]),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  for (var i = 0; i < guideSteps.length; i++)
                    _StepPage(step: guideSteps[i], index: i),
                  const _DisclaimerPage(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: last
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      _acceptBox(context),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('onboarding-start'),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(64, 50),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(17))),
                          onPressed: _accepted ? _finish : null,
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                      widget.replay
                                          ? 'Revenir à l’application'
                                          : 'Accéder à l’application',
                                      overflow: TextOverflow.ellipsis),
                                ),
                                const SizedBox(width: 10),
                                const Icon(Icons.arrow_forward, size: 18),
                              ]),
                        ),
                      ),
                    ])
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('onboarding-next'),
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(64, 50),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(17))),
                        onPressed: () => _goTo(_page + 1),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_page == _lastPage - 1
                                  ? 'Commencer'
                                  : 'Continuer'),
                              const SizedBox(width: 10),
                              const Icon(Icons.arrow_forward, size: 18),
                            ]),
                      ),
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
  final int index;
  const _StepPage({required this.step, required this.index});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: AppColors.forestDeep,
                width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(step.image,
                      fit: BoxFit.cover, excludeFromSemantics: true),
                  // Réticule d'observation
                  Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.57,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xCCE6EBC9), width: 1),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: PdTag(
                        text: step.plate,
                        background: AppColors.paper,
                        foreground: AppColors.forest),
                  ),
                  const Positioned(
                    left: 12,
                    bottom: 12,
                    child: PdTag(
                        icon: Icons.eco_outlined,
                        text: 'CARNET DE TERRAIN',
                        background: AppColors.forestDeep,
                        foreground: Color(0xFFF5FAF2)),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(step.title,
              style: theme.textTheme.headlineMedium?.copyWith(
                  fontSize: 30, height: 1.15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 9),
          Text(step.intro,
              style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14, height: 1.45, color: scheme.onSurfaceVariant)),
          for (final (icon, text) in step.howTo)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Icon(icon, size: 17, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(text,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.primary))),
              ]),
            ),
          const SizedBox(height: 16),
          Row(children: [
            for (var i = 0; i < guideSteps.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(right: 6),
                width: i == index ? 24 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == index ? scheme.primary : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DisclaimerPage extends StatelessWidget {
  const _DisclaimerPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget point(String title, String text) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: PdCard(
            shadow: false,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const PdIconBox(icon: Icons.check, size: 32, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(text,
                          style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.4, color: scheme.onSurfaceVariant)),
                    ]),
              ),
            ]),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      children: [
        PdCard(
          color: scheme.primaryContainer,
          shadow: false,
          radius: 22,
          padding: const EdgeInsets.all(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const PdLogo(size: 46),
            const SizedBox(height: 12),
            Text('Avant de commencer',
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimaryContainer)),
            const SizedBox(height: 8),
            Text(
                'Cet outil vous aide à observer des feuilles. '
                'Il ne fournit pas de diagnostic phytosanitaire.',
                style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: scheme.onPrimaryContainer)),
          ]),
        ),
        const SizedBox(height: 7),
        point('Des indices visuels',
            'Les résultats décrivent ce qui est visible sur la photo, pas la cause d’un symptôme.'),
        point('Des résultats illustratifs',
            'La simulation montre un exemple. Le modèle IA peut se tromper.'),
        point(
            'Une démarche pédagogique',
            'L’application ne donne aucun traitement. Pour une décision agricole, '
                'demandez l’avis d’une personne qualifiée.'),
      ],
    );
  }
}
