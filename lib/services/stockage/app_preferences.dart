import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférences de l'application : premier lancement (avertissement accepté)
/// et thème clair / sombre. Sauvegardées localement.
class AppPreferences extends ChangeNotifier {
  static const _kOnboarding = 'plantdoctor.onboardingDone';
  static const _kTheme = 'plantdoctor.themeMode';

  bool _onboardingDone;
  ThemeMode _themeMode;

  AppPreferences(
      {bool onboardingDone = false, ThemeMode themeMode = ThemeMode.system})
      : _onboardingDone = onboardingDone,
        _themeMode = themeMode;

  bool get onboardingDone => _onboardingDone;
  ThemeMode get themeMode => _themeMode;

  static Future<AppPreferences> load() async {
    final p = await SharedPreferences.getInstance();
    final theme = ThemeMode.values.firstWhere(
      (m) => m.name == p.getString(_kTheme),
      orElse: () => ThemeMode.system,
    );
    return AppPreferences(
        onboardingDone: p.getBool(_kOnboarding) ?? false, themeMode: theme);
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kOnboarding, true);
  }

  /// Bascule clair <-> sombre (en partant du thème réellement affiché).
  Future<void> toggleDark(Brightness current) async {
    _themeMode = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kTheme, _themeMode.name);
  }
}
