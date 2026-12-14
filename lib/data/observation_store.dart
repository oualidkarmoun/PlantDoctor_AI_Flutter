import 'package:flutter/foundation.dart';

import '../models/leaf_category.dart';
import '../models/plant_observation.dart';

/// État PARTAGÉ entre plusieurs écrans (Analyse, Historique, Accueil) :
/// géré avec Provider (voir main.dart).
///
/// L'état LOCAL d'un seul écran (ex. image sélectionnée dans la galerie,
/// chargement de l'analyse) se gère avec StatefulWidget + setState.
class ObservationStore extends ChangeNotifier {
  final List<PlantObservation> _items = [];

  /// Observations de la plus récente à la plus ancienne.
  List<PlantObservation> get observations {
    final list = [..._items]..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  PlantObservation add({
    required String imageId,
    required LeafCategory category,
    String notes = '',
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();
    final obs = PlantObservation(
      id: '${now.microsecondsSinceEpoch}-${_items.length}',
      imageId: imageId,
      category: category,
      date: now,
      notes: notes.trim(),
    );
    _items.add(obs);
    notifyListeners();
    return obs;
  }

  void updateNotes(String id, String notes) {
    final i = _items.indexWhere((o) => o.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(notes: notes.trim());
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((o) => o.id == id);
    notifyListeners();
  }

  /// Filtre par catégorie et/ou par jour (null = pas de filtre).
  List<PlantObservation> filter({LeafCategory? category, DateTime? day}) {
    return observations.where((o) {
      if (category != null && o.category != category) return false;
      if (day != null &&
          (o.date.year != day.year ||
              o.date.month != day.month ||
              o.date.day != day.day)) {
        return false;
      }
      return true;
    }).toList();
  }
}
