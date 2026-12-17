import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_result.dart';
import '../models/leaf_category.dart';
import '../models/plant_observation.dart';

/// Filtre de date proposé dans l'historique.
enum DateFilter { all, today, last7Days, day }

/// État partagé de l'historique (Provider + ChangeNotifier).
/// Sauvegarde locale en JSON dans SharedPreferences.
class ObservationStore extends ChangeNotifier {
  static const storageKey = 'plantdoctor.observations.v1';

  /// Appelé après chaque ajout / suppression avec la dernière observation
  /// (widget d'écran d'accueil). Null dans les tests.
  final void Function(PlantObservation? latest)? onLatestChanged;

  ObservationStore({this.onLatestChanged});

  final List<PlantObservation> _items = [];
  bool _loaded = false;
  int _skippedOnLoad = 0;

  bool get isLoaded => _loaded;

  /// Nombre d'entrées illisibles ignorées au chargement.
  int get skippedOnLoad => _skippedOnLoad;

  /// Observations triées de la plus récente à la plus ancienne.
  List<PlantObservation> get observations {
    final list = [..._items];
    list.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    _items.clear();
    _skippedOnLoad = 0;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final e in decoded) {
            final obs = e is Map<String, dynamic>
                ? PlantObservation.tryFromJson(e)
                : null;
            if (obs == null) {
              _skippedOnLoad++;
            } else {
              _items.add(obs);
            }
          }
        }
      } on FormatException {
        _skippedOnLoad++; // JSON corrompu : on repart d'un historique vide
      }
    }
    _loaded = true;
    notifyListeners();
    final list = observations;
    onLatestChanged?.call(list.isEmpty ? null : list.first);
  }

  Future<void> _save({bool latestChanged = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        storageKey, jsonEncode(_items.map((o) => o.toJson()).toList()));
    if (latestChanged) {
      final list = observations;
      onLatestChanged?.call(list.isEmpty ? null : list.first);
    }
  }

  Future<PlantObservation> add({
    required String imageId,
    required AnalysisResult result,
    String notes = '',
    String? imagePath,
    DateTime? date,
  }) async {
    final now = date ?? DateTime.now();
    // Identifiant unique, même pour deux ajouts dans la même microseconde
    // (sinon modifier/supprimer l'une toucherait aussi l'autre).
    var stamp = now.microsecondsSinceEpoch;
    while (_items.any((o) => o.id == '$stamp')) {
      stamp++;
    }
    final obs = PlantObservation(
      id: '$stamp',
      imageId: imageId,
      imagePath: imagePath,
      category: result.category,
      date: now,
      notes: notes.trim(),
      score: result.score,
      probabilities: Map.of(result.probabilities),
      inferenceMs: result.inferenceTime?.inMilliseconds,
    );
    _items.add(obs);
    notifyListeners();
    await _save();
    return obs;
  }

  /// Observation par identifiant (null si elle a été supprimée).
  PlantObservation? byId(String id) {
    for (final o in _items) {
      if (o.id == id) return o;
    }
    return null;
  }

  Future<void> updateNotes(String id, String notes) async {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(notes: notes.trim());
    notifyListeners();
    await _save(latestChanged: false);
  }

  Future<void> remove(String id) async {
    _items.removeWhere((o) => o.id == id);
    notifyListeners();
    await _save();
  }

  /// Réinsère une observation supprimée (bouton "Annuler").
  Future<void> restore(PlantObservation obs) async {
    if (_items.any((o) => o.id == obs.id)) return;
    _items.add(obs);
    notifyListeners();
    await _save();
  }

  /// Recherche / filtre : catégorie, date et texte des notes.
  List<PlantObservation> filter({
    Set<LeafCategory> categories = const {},
    DateFilter dateFilter = DateFilter.all,
    DateTime? day,
    String query = '',
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final q = query.trim().toLowerCase();
    return observations.where((o) {
      if (categories.isNotEmpty && !categories.contains(o.category)) {
        return false;
      }
      final d = DateTime(o.date.year, o.date.month, o.date.day);
      switch (dateFilter) {
        case DateFilter.all:
          break;
        case DateFilter.today:
          if (d != today) return false;
          break;
        case DateFilter.last7Days:
          if (d.isBefore(today.subtract(const Duration(days: 6)))) return false;
          break;
        case DateFilter.day:
          if (day != null && d != DateTime(day.year, day.month, day.day)) {
            return false;
          }
          break;
      }
      if (q.isNotEmpty &&
          !o.notes.toLowerCase().contains(q) &&
          !o.category.label.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }
}
