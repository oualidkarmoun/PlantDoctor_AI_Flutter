import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférences de l'application : premier lancement (avertissement accepté),
/// thème clair / sombre, vibrations et rappels. Sauvegardées localement.
class AppPreferences extends ChangeNotifier {
  static const _kOnboarding = 'plantdoctor.onboardingDone';
  static const _kTheme = 'plantdoctor.themeMode';
  static const _kVibration = 'plantdoctor.vibrationEnabled';
  static const _kReminders = 'plantdoctor.remindersEnabled';
  static const _kReminderDays = 'plantdoctor.reminderDays';

  bool _onboardingDone;
  ThemeMode _themeMode;
  bool _vibrationEnabled;
  bool _remindersEnabled;
  int _reminderDays;

  AppPreferences(
      {bool onboardingDone = false,
      ThemeMode themeMode = ThemeMode.system,
      bool vibrationEnabled = true,
      bool remindersEnabled = true,
      int reminderDays = 3})
      : _onboardingDone = onboardingDone,
        _themeMode = themeMode,
        _vibrationEnabled = vibrationEnabled,
        _remindersEnabled = remindersEnabled,
        _reminderDays = reminderDays;

  bool get onboardingDone => _onboardingDone;
  ThemeMode get themeMode => _themeMode;
  bool get vibrationEnabled => _vibrationEnabled;
  bool get remindersEnabled => _remindersEnabled;
  int get reminderDays => _reminderDays;

  static Future<AppPreferences> load() async {
    final p = await SharedPreferences.getInstance();
    final theme = ThemeMode.values.firstWhere(
      (m) => m.name == p.getString(_kTheme),
      orElse: () => ThemeMode.system,
    );
    return AppPreferences(
        onboardingDone: p.getBool(_kOnboarding) ?? false,
        themeMode: theme,
        vibrationEnabled: p.getBool(_kVibration) ?? true,
        remindersEnabled: p.getBool(_kReminders) ?? true,
        reminderDays: p.getInt(_kReminderDays) ?? 3);
  }

  Future<void> setVibrationEnabled(bool value) async {
    _vibrationEnabled = value;
    await _saved((p) => p.setBool(_kVibration, value));
  }

  Future<void> setRemindersEnabled(bool value) async {
    _remindersEnabled = value;
    await _saved((p) => p.setBool(_kReminders, value));
  }

  Future<void> setReminderDays(int value) async {
    _reminderDays = value;
    await _saved((p) => p.setInt(_kReminderDays, value));
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    await _saved((p) => p.setBool(_kOnboarding, true));
  }

  /// Bascule clair <-> sombre (en partant du thème réellement affiché).
  Future<void> toggleDark(Brightness current) async {
    _themeMode = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    await _saved((p) => p.setString(_kTheme, _themeMode.name));
  }

  /// Prévient l'interface tout de suite, puis enregistre sur le téléphone.
  Future<void> _saved(Future<bool> Function(SharedPreferences p) save) async {
    notifyListeners();
    await save(await SharedPreferences.getInstance());
  }
}
