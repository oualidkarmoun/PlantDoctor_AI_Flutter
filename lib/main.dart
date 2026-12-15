import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const PlantDoctorApp());
}

class PlantDoctorApp extends StatelessWidget {
  const PlantDoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlantDoctor AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) {
          return HomeScreen(
            onAnalyze: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TemporaryPage(
                    title: 'Analyse',
                    message: 'L’écran d’analyse sera ajouté ensuite.',
                  ),
                ),
              );
            },
            onHistory: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TemporaryPage(
                    title: 'Historique',
                    message: 'L’écran d’historique sera ajouté ensuite.',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class TemporaryPage extends StatelessWidget {
  final String title;
  final String message;

  const TemporaryPage({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}