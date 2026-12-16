import 'package:flutter/foundation.dart';

import '../../models/analysis_result.dart';

/// Mode d'analyse choisi (partagé entre Accueil, Galerie et Analyse).
class AnalysisSettings extends ChangeNotifier {
  AnalysisMode _mode = AnalysisMode.simulation;

  AnalysisMode get mode => _mode;

  set mode(AnalysisMode value) {
    if (value == _mode) return;
    _mode = value;
    notifyListeners();
  }
}
