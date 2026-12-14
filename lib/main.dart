import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/observation_store.dart';

void main() {
  runApp(
    // L'historique des observations est partagé par toute l'application.
    ChangeNotifierProvider(
      create: (_) => ObservationStore(),
      child: const PlantDoctorApp(),
    ),
  );
}

class PlantDoctorApp extends StatelessWidget {
  const PlantDoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'PlantDoctor AI',
      debugShowCheckedModeBanner: false,
      // TODO(équipe) : remplacer par l'écran d'accueil (lib/screens/).
      home: Scaffold(),
    );
  }
}
