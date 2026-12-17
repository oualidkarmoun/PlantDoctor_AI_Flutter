import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../models/plant_observation.dart';

/// Statistiques calculées à partir de l'historique (écran Statistiques).
class HistoryStats {
  final int total;
  final Map<LeafCategory, int> byCategory;
  final Map<AnalysisMode, int> byMode;

  /// Nombre d'observations pour chacun des 7 derniers jours (le plus ancien d'abord).
  final List<({DateTime day, int count})> last7Days;

  /// Pour le mode modèle : % de prédictions identiques aux données locales.
  final int modelChecked;
  final int modelAgreements;

  const HistoryStats({
    required this.total,
    required this.byCategory,
    required this.byMode,
    required this.last7Days,
    required this.modelChecked,
    required this.modelAgreements,
  });

  LeafCategory? get mostFrequent {
    if (total == 0) return null;
    return byCategory.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  double share(LeafCategory c) => total == 0 ? 0 : (byCategory[c] ?? 0) / total;
}

/// [expectedOf] renvoie la catégorie locale d'une image (null si photo perso).
HistoryStats computeStats(
  List<PlantObservation> items, {
  required DateTime now,
  LeafCategory? Function(String imageId)? expectedOf,
}) {
  final byCategory = {for (final c in LeafCategory.values) c: 0};
  final byMode = {for (final m in AnalysisMode.values) m: 0};
  final today = DateTime(now.year, now.month, now.day);
  final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
  final perDay = List.filled(7, 0);
  var checked = 0, agree = 0;

  for (final o in items) {
    byCategory[o.category] = byCategory[o.category]! + 1;
    byMode[o.mode] = byMode[o.mode]! + 1;
    final d = DateTime(o.date.year, o.date.month, o.date.day);
    final i = days.indexOf(d);
    if (i >= 0) perDay[i]++;
    if (o.mode == AnalysisMode.model) {
      final expected = expectedOf?.call(o.imageId);
      if (expected != null) {
        checked++;
        if (expected == o.category) agree++;
      }
    }
  }
  return HistoryStats(
    total: items.length,
    byCategory: byCategory,
    byMode: byMode,
    last7Days: [for (var i = 0; i < 7; i++) (day: days[i], count: perDay[i])],
    modelChecked: checked,
    modelAgreements: agree,
  );
}

/// Export CSV (séparateur ;, lisible par Excel en français).
String observationsToCsv(List<PlantObservation> items) {
  String esc(String v) => '"${v.replaceAll('"', '""').replaceAll('\n', ' ')}"';
  final b = StringBuffer('date;image;categorie;mode;score;notes\n');
  for (final o in items) {
    b.writeln([
      o.date.toIso8601String().substring(0, 16).replaceAll('T', ' '),
      o.imageId,
      o.category.label,
      o.mode == AnalysisMode.simulation
          ? 'simulation (score fictif)'
          : 'modele TFLite',
      (o.score * 100).round().toString(),
      esc(o.notes),
    ].join(';'));
  }
  return b.toString();
}
