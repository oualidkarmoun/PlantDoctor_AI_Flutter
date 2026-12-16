import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsBinding;
import 'package:provider/provider.dart';

import 'screens/demarrage/main_navigation_screen.dart';
import 'screens/demarrage/onboarding_screen.dart';
import 'screens/demarrage/splash_screen.dart';
import 'services/appareil/home_widget_service.dart';
import 'services/ia/analysis_mode_settings.dart';
import 'services/stockage/app_preferences.dart';
import 'services/ia/classifier_factory.dart';
import 'services/ia/leaf_classifier.dart';
import 'services/stockage/observation_store.dart';
import 'services/navigation/bottom_tab_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web : active l'arbre d'accessibilité (lecteurs d'écran, tests automatisés).
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final prefs = await AppPreferences.load();
  runApp(PlantDoctorApp(
    // Le widget d'accueil Android suit la dernière analyse de l'historique.
    store: ObservationStore(onLatestChanged: HomeWidgetService.showLatest)
      ..load(),
    classifier: createLeafClassifier(),
    preferences: prefs,
  ));
}

/// Racine de l'application.
/// État PARTAGÉ (historique, mode d'analyse, onglet, préférences, classifieur)
/// -> Provider. État LOCAL (sélection, chargement, filtres) -> setState.
class PlantDoctorApp extends StatelessWidget {
  final ObservationStore store;
  final LeafClassifier classifier;
  final AnalysisSettings? settings;
  final AppPreferences? preferences;
  final bool showSplash;

  /// Afficher le guide d'utilisation à chaque démarrage.
  final bool showGuide;

  const PlantDoctorApp({
    super.key,
    required this.store,
    required this.classifier,
    this.settings,
    this.preferences,
    this.showSplash = true,
    this.showGuide = true,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider(create: (_) => settings ?? AnalysisSettings()),
        ChangeNotifierProvider(create: (_) => preferences ?? AppPreferences()),
        ChangeNotifierProvider(create: (_) => ShellController()),
        Provider<LeafClassifier>.value(value: classifier),
      ],
      child: Consumer<AppPreferences>(
        builder: (context, prefs, _) {
          // Le guide s'affiche à chaque démarrage (bouton « Passer »).
          final Widget start = showGuide || !prefs.onboardingDone
              ? const OnboardingScreen()
              : const AppShell();
          return MaterialApp(
            title: 'PlantDoctor AI',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: prefs.themeMode,
            // Web : sur un grand écran, l'app s'affiche dans un cadre de téléphone.
            builder: (context, child) =>
                kIsWeb ? _PhoneFrame(child: child!) : child!,
            home: showSplash ? SplashScreen(next: start) : start,
          );
        },
      ),
    );
  }
}

class _PhoneFrame extends StatelessWidget {
  final Widget child;
  const _PhoneFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.width < 600) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xFF0B120D) : const Color(0xFFDCE6D5),
      child: Center(
        child: Container(
          width: 400,
          height: size.height - 32 > 820 ? 820 : size.height - 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: const Color(0xFF111A13), width: 10),
            boxShadow: const [
              BoxShadow(
                  blurRadius: 40, color: Colors.black38, offset: Offset(0, 16))
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(size: const Size(380, 800)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
