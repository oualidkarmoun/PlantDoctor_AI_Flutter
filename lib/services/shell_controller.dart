import 'package:flutter/foundation.dart';

/// Onglet actif de la barre de navigation du bas.
class ShellController extends ChangeNotifier {
  static const home = 0, gallery = 1, history = 2, stats = 3;

  int _index = home;
  int get index => _index;

  void goTo(int i) {
    if (i == _index) return;
    _index = i;
    notifyListeners();
  }
}
