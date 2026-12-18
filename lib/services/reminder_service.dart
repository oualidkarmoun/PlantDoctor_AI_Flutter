import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/analysis_result.dart';
import '../models/leaf_category.dart';

/// Rappel local : après un résultat « taches » ou « jaunissement »,
/// une notification revient après quelques jours (3 par défaut, réglable
/// dans les paramètres) pour revérifier la plante.
class ReminderService {
  static const Duration delay = Duration(days: 3);

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Catégories qui déclenchent un rappel.
  static bool needsReminder(LeafCategory category) =>
      category == LeafCategory.taches || category == LeafCategory.jaunissement;

  /// Identifiant stable par image : relancer l'analyse de la même feuille
  /// remplace le rappel au lieu d'en créer un deuxième.
  static int notificationId(String imageKey) {
    var hash = 0x811c9dc5; // FNV-1a 32 bits
    for (final unit in imageKey.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  static String reminderBody(LeafCategory category, String? leafName,
      {int days = 3}) {
    final what = leafName ?? 'votre feuille';
    final ago = days == 1 ? 'Hier' : 'Il y a $days jours';
    return '$ago : « ${category.label} » sur $what. '
        'Reprenez une photo pour voir si la plante évolue.';
  }

  static Future<void> _init() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    // Android 13+ : demande l'autorisation d'afficher des notifications.
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  /// Programme le rappel si la catégorie le demande. Ne fait rien sur le web.
  static Future<void> scheduleIfNeeded({
    required AnalysisResult result,
    required String imageKey,
    String? leafName,
    Duration after = delay,
  }) async {
    if (kIsWeb || !needsReminder(result.category)) return;
    try {
      await _init();
      await _plugin.zonedSchedule(
        id: notificationId(imageKey),
        title: 'Revérifier votre plante',
        body: reminderBody(result.category, leafName, days: after.inDays),
        // Instant absolu : UTC suffit, pas besoin du fuseau du téléphone.
        scheduledDate: tz.TZDateTime.now(tz.UTC).add(after),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'rappels_plantes',
            'Rappels de vérification',
            channelDescription:
                'Rappel quelques jours après une feuille avec taches ou jaunissement',
          ),
        ),
        // Pas besoin d'alarme exacte (aucune permission spéciale).
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Rappel non programmé : $e');
    }
  }
}
