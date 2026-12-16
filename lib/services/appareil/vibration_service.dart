import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Courte vibration quand le résultat de l'analyse s'affiche.
class VibrationService {
  /// Durée de la vibration (ms).
  static const int resultDurationMs = 120;

  static Future<void> resultShown() async {
    if (kIsWeb) return;
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(duration: resultDurationMs);
        return;
      }
    } catch (_) {
      // Plugin absent (tests) ou appareil sans vibreur : on passe au retour
      // haptique du système.
    }
    await HapticFeedback.mediumImpact();
  }
}
