import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:home_widget/home_widget.dart';

import '../../models/analysis_result.dart';
import '../../models/leaf_category.dart';
import '../../models/plant_observation.dart';
import '../../widgets/commun/date_formatter.dart';

/// Widget d'écran d'accueil Android : affiche la dernière analyse.
/// Le côté natif est dans android/.../PlantDoctorWidgetProvider.kt.
class HomeWidgetService {
  static const qualifiedAndroidName =
      'ma.eniad.plant_doctor_ai.PlantDoctorWidgetProvider';

  /// Textes et couleur envoyés au widget (null = historique vide).
  static Map<String, String> widgetData(PlantObservation? latest) {
    if (latest == null) {
      return const {
        'widget_title': 'Aucune analyse',
        'widget_details': 'Analysez une feuille pour la voir ici',
        'widget_color': '#2E7D32',
      };
    }
    final simulation = latest.mode == AnalysisMode.simulation;
    final argb = latest.category.color.toARGB32();
    return {
      'widget_title': simulation
          ? '${latest.category.label} (simulation)'
          : latest.category.label,
      'widget_details':
          '${simulation ? 'Score fictif' : 'Confiance'} : ${(latest.score * 100).round()} % · ${formatDay(latest.date)}',
      'widget_color':
          '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
    };
  }

  /// Appelé à chaque modification de l'historique.
  static Future<void> showLatest(PlantObservation? latest) async {
    if (kIsWeb) return;
    try {
      for (final e in widgetData(latest).entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: qualifiedAndroidName);
    } catch (e) {
      debugPrint('Widget non mis à jour : $e');
    }
  }
}
