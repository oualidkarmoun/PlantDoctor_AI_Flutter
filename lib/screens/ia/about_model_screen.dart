import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../models/leaf_category.dart';
import '../../widgets/commun/sheet_section_card.dart';

/// Écran bonus : informations sur le classifieur (données, métriques, limites).
/// Les chiffres sont lus dans assets/model/model_metrics.json, produit par le
/// script d'entraînement.
class AboutModelScreen extends StatelessWidget {
  const AboutModelScreen({super.key});

  Future<Map<String, dynamic>?> _load() async {
    try {
      return jsonDecode(
              await rootBundle.loadString('assets/model/model_metrics.json'))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Le modèle IA')),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final m = snap.data;
          final test = m?['test'] as Map<String, dynamic>?;
          final perClass = test?['per_class'] as Map<String, dynamic>?;
          final cm = (test?['confusion_matrix'] as List?)?.cast<List>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionCard(
                title: 'Deux modes',
                icon: Icons.compare_arrows,
                items: [
                  'Simulation locale : table image → catégorie, score fictif. Aucun calcul d’IA.',
                  'Modèle TFLite : MobileNetV2 (transfer learning) exécuté sur le téléphone, hors ligne.',
                ],
              ),
              if (m == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                        'model_metrics.json introuvable : le modèle n’a pas été ajouté aux assets.'),
                  ),
                )
              else ...[
                SectionCard(
                  title: 'Entraînement',
                  icon: Icons.school_outlined,
                  items: [
                    'Données : ${m['dataset']}',
                    'Architecture : ${m['model']}',
                    'Images : ${m['split']?['train']} entraînement / ${m['split']?['val']} validation / ${m['split']?['test']} test',
                    'Taille du modèle : ${m['tflite_size_mb']} Mo (float16)',
                  ],
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Résultats sur le jeu de test',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                            'Exactitude (accuracy) : ${((test?['accuracy'] as num? ?? 0) * 100).toStringAsFixed(1)} %',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        if (perClass != null)
                          Table(
                            border: TableBorder.all(color: Colors.black12),
                            children: [
                              const TableRow(children: [
                                _Cell('Catégorie', bold: true),
                                _Cell('Précision', bold: true),
                                _Cell('Rappel', bold: true),
                                _Cell('F1', bold: true),
                              ]),
                              for (final e in perClass.entries)
                                TableRow(children: [
                                  _Cell(
                                      LeafCategoryInfo.fromName(e.key)?.label ??
                                          e.key),
                                  _Cell(_pct(e.value['precision'])),
                                  _Cell(_pct(e.value['recall'])),
                                  _Cell(_pct(e.value['f1'])),
                                ]),
                            ],
                          ),
                        if (cm != null) ...[
                          const SizedBox(height: 12),
                          const Text(
                              'Matrice de confusion (lignes = vraie catégorie) :'),
                          const SizedBox(height: 4),
                          Table(
                            border: TableBorder.all(color: Colors.black12),
                            children: [
                              TableRow(children: [
                                const _Cell(''),
                                for (final c in LeafCategory.values)
                                  _Cell(c.label, bold: true),
                              ]),
                              for (var i = 0; i < cm.length; i++)
                                TableRow(children: [
                                  _Cell(LeafCategory.values[i].label,
                                      bold: true),
                                  for (final v in cm[i]) _Cell('$v'),
                                ]),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              const SectionCard(
                title: 'Limites à connaître',
                icon: Icons.warning_amber_outlined,
                items: [
                  'PlantVillage = photos prises en laboratoire, une feuille sur fond uni : sur des photos de terrain, la précision chute fortement (effet de domaine).',
                  'Seulement 3 catégories descriptives : le modèle ne reconnaît pas d’autres problèmes et classe toujours dans l’une des 3.',
                  'Le score de confiance n’est pas une probabilité calibrée de maladie.',
                  'Plusieurs photos d’une même feuille peuvent exister dans PlantVillage : le score de test est probablement optimiste.',
                  'Aucune validation agronomique : ce n’est pas un outil de diagnostic.',
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  static String _pct(dynamic v) =>
      v is num ? '${(v * 100).toStringAsFixed(1)} %' : '-';
}

class _Cell extends StatelessWidget {
  final String text;
  final bool bold;
  const _Cell(this.text, {this.bold = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(6),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      );
}
