import 'package:flutter/material.dart';

void main() {
  runApp(const PlantDoctorApp());
}

class PlantDoctorApp extends StatelessWidget {
  const PlantDoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'PlantDoctor AI',
      debugShowCheckedModeBanner: false,
      home: Scaffold(),
    );
  }
}
