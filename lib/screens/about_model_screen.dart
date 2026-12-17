import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/leaf_category.dart';
import '../theme/app_theme.dart';
import '../widgets/pd_ui.dart';

/// À propos du modèle IA (maquette Figma « 18 ») : fonctionnement,
/// limites, résultats sur le jeu de test, données d'entraînement.
/// Les chiffres sont lus dans assets/model/metrics.json, produit par le
/// script d'entraînement.
class AboutModelScreen extends StatelessWidget {
  const AboutModelScreen({super.key});

  Future<Map<String, dynamic>?> _load() async {
    try {
      return jsonDecode(
              await rootBundle.loadString('assets/model/metrics.json'))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = TextStyle(
        fontSize: 16, fontWeight: FontWeight.w600, color: scheme.onSurface);
    return Scaffold(
      appBar: const PdTopBar(title: 'À propos du modèle IA', back: true),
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
          String f1(String k) =>
              _dec((perClass?[k] as Map?)?['f1'] as num?, digits: 3);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              const _ModelHero(),
              const SizedBox(height: 10),
              PdCard(
                padding: const EdgeInsets.all(15),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('De l’image à l’indice', style: title),
                      const _Step('01', 'Lire l’image',
                          'Le modèle relève des motifs de couleur et de texture.'),
                      const _Step('02', 'Comparer des catégories',
                          'Il associe ces motifs aux catégories visuelles proposées.'),
                      const _Step('03', 'Présenter un score',
                          'Le score indique la correspondance estimée avec une catégorie.'),
                    ]),
              ),
              const SizedBox(height: 10),
              PdCard(
                color: scheme.tertiaryContainer,
                shadow: false,
                padding: const EdgeInsets.all(15),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: scheme.onTertiaryContainer),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ce que le modèle ne dit pas',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      for (final l in _limits)
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text('•  $l',
                              style:
                                  const TextStyle(fontSize: 12.5, height: 1.4)),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (m == null)
                const PdNotice(
                    text:
                        'metrics.json introuvable : le modèle n’a pas été ajouté aux assets.')
              else ...[
                PdCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Résultats sur le jeu de test', style: title),
                        _Step('%', 'Précision : ${_pct(test?['accuracy'])}',
                            'Mesurée sur ${_thousands(m['split']?['test'])} images jamais vues pendant l’entraînement.'),
                        _Step('F1', 'Score F1 par catégorie',
                            'Saine ${f1('saine')} · Taches ${f1('taches')} · Jaunissement ${f1('jaunissement')} (1 = parfait).'),
                        if (cm != null) ...[
                          const SizedBox(height: 12),
                          Text(
                              'Matrice de confusion (lignes = vraie catégorie)',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                          const SizedBox(height: 6),
                          Table(
                            border: TableBorder.all(
                                color: scheme.outlineVariant,
                                borderRadius: BorderRadius.circular(8)),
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
                      ]),
                ),
                const SizedBox(height: 10),
                PdCard(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Entraînement', style: title),
                        _Step('DB', 'Données', '${m['dataset']}'),
                        _Step('IA', 'Architecture', '${m['model']}'),
                        _Step('N', 'Images',
                            '${_thousands(m['split']?['train'])} entraînement · ${_thousands(m['split']?['val'])} validation · ${_thousands(m['split']?['test'])} test'),
                        _Step('Mo', 'Taille du modèle',
                            '${_dec(m['tflite_size_mb'] as num?, digits: 2)} Mo (float16), exécuté hors ligne sur le téléphone.'),
                      ]),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static const _limits = [
    'La lumière, le cadrage et des feuilles peu représentées peuvent modifier le résultat. Le score n’identifie ni cause ni traitement.',
    'PlantVillage = photos de laboratoire, une feuille sur fond uni : sur des photos de terrain, la précision chute fortement.',
    'Seulement 3 catégories descriptives : une autre feuille est quand même classée dans l’une des trois.',
    'Le score n’est pas une probabilité calibrée ; aucune validation agronomique.',
  ];

  static String _pct(dynamic v) =>
      v is num ? '${_dec(v * 100, digits: 1)} %' : '-';

  /// 0.9663 -> « 0,966 » (virgule française).
  static String _dec(num? v, {int digits = 1}) =>
      v == null ? '-' : v.toStringAsFixed(digits).replaceAll('.', ',');

  /// 1080 -> « 1 080 ».
  static String _thousands(dynamic v) {
    if (v is! num) return '-';
    final s = v.round().toString();
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '\u202F');
  }
}

/// Bandeau sombre « Que voit le modèle ? » avec photo à droite.
class _ModelHero extends StatelessWidget {
  const _ModelHero();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 178,
        color: AppColors.forestDeep,
        child: Row(children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('VISION PAR ORDINATEUR',
                      style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD4E8BA))),
                  SizedBox(height: 8),
                  Text('Que voit\nle modèle ?',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 25,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  SizedBox(height: 8),
                  Text('Des motifs visuels,\npas l’état réel de la plante.',
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFF5FAF2))),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 128,
            height: double.infinity,
            child: Image.asset('assets/images/guide_comparer.jpg',
                fit: BoxFit.cover, excludeFromSemantics: true),
          ),
        ]),
      ),
    );
  }
}

/// Étape numérotée : pastille 29 px + titre + explication.
class _Step extends StatelessWidget {
  final String badge;
  final String title;
  final String text;
  const _Step(this.badge, this.title, this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(15)),
          child: Text(badge,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.onPrimaryContainer)),
        ),
        const SizedBox(width: 9),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(text,
                style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: scheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }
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
                fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
      );
}
