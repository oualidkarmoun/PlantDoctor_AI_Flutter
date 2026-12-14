import 'package:flutter_test/flutter_test.dart';

import 'package:plantdoctor_ai/main.dart';

void main() {
  testWidgets("L'application démarre sur l'Accueil", (tester) async {
    await tester.pumpWidget(const PlantDoctorApp());
    expect(find.text('Accueil'), findsWidgets);
    expect(find.text('Galerie'), findsOneWidget);
    expect(find.text('Historique'), findsOneWidget);
  });
}
