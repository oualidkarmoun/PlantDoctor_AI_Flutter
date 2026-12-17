import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/category_sheets.dart';
import '../models/leaf_category.dart';
import '../models/plant_observation.dart';
import '../widgets/date_format.dart';

/// Rapport PDF d'une observation : photo, résultat du modèle, fiche
/// descriptive et note personnelle.
class PdfReportService {
  static const _forest = PdfColor.fromInt(0xFF1E5631);
  static const _forestDeep = PdfColor.fromInt(0xFF153D26);
  static const _leafSurface = PdfColor.fromInt(0xFFDCEBD6);
  static const _paper = PdfColor.fromInt(0xFFF5F7F1);
  static const _ink = PdfColor.fromInt(0xFF18291E);
  static const _inkSoft = PdfColor.fromInt(0xFF536458);
  static const _line = PdfColor.fromInt(0xFFDDE6D7);
  static const _track = PdfColor.fromInt(0xFFE4EAE0);
  static const _sand = PdfColor.fromInt(0xFFFAEECF);
  static const _sandInk = PdfColor.fromInt(0xFF5D471C);

  static PdfColor _pdf(int argb) => PdfColor.fromInt(argb);

  /// Nom du fichier : plantdoctor_observation_20261217_1405.pdf
  static String fileName(PlantObservation o) {
    String two(int v) => v.toString().padLeft(2, '0');
    final d = o.date;
    return 'plantdoctor_observation_${d.year}${two(d.month)}${two(d.day)}'
        '_${two(d.hour)}${two(d.minute)}.pdf';
  }

  static Future<pw.ThemeData> _theme() async {
    Future<pw.Font> font(String path) async =>
        pw.Font.ttf(await rootBundle.load(path));
    final fallback = await font('assets/fonts/DejaVuSans.ttf');
    return pw.ThemeData.withFont(
      base: await font('assets/fonts/Poppins-400.ttf'),
      bold: await font('assets/fonts/Poppins-700.ttf'),
      fontFallback: [fallback],
    );
  }

  static Future<pw.ImageProvider?> _photo(String? path) async {
    if (path == null || kIsWeb) return null;
    try {
      final f = File(path);
      if (!await f.exists()) return null;
      return pw.MemoryImage(await f.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  /// Construit le document PDF (format A4).
  static Future<Uint8List> build(PlantObservation o) async {
    final theme = await _theme();
    final photo = await _photo(o.imagePath);
    final logo = pw.MemoryImage(
        (await rootBundle.load('assets/images/logo.png')).buffer.asUint8List());
    final result = o.toResult();
    final c = o.category;
    final sheet = categorySheets[c]!;
    final catColor = _pdf(c.strong.toARGB32());
    final catSoft = _pdf(c.container.toARGB32());

    final doc = pw.Document(
      title: 'Observation PlantDoctor AI — ${formatDay(o.date)}',
      author: 'PlantDoctor AI',
      creator: 'PlantDoctor AI',
    );

    pw.Widget sectionTitle(String text) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Text(text,
              style: pw.TextStyle(
                  fontSize: 12.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _forestDeep)),
        );

    pw.Widget bullets(List<String> items, PdfColor dot,
            {PdfColor color = _inkSoft}) =>
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (final t in items)
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 3),
                child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        margin: const pw.EdgeInsets.only(top: 4.5, right: 7),
                        width: 4.5,
                        height: 4.5,
                        decoration: pw.BoxDecoration(
                            color: dot, shape: pw.BoxShape.circle),
                      ),
                      pw.Expanded(
                          child: pw.Text(t,
                              style: pw.TextStyle(
                                  fontSize: 10, color: color, lineSpacing: 2))),
                    ]),
              ),
          ],
        );

    pw.Widget box(pw.Widget child, {PdfColor? color, PdfColor? border}) =>
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: color ?? PdfColors.white,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: border ?? _line, width: 0.8),
          ),
          child: child,
        );

    pw.Widget infoRow(String label, String value) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Row(children: [
            pw.SizedBox(
              width: 72,
              child: pw.Text(label,
                  style: const pw.TextStyle(fontSize: 9, color: _inkSoft)),
            ),
            pw.Expanded(
              child: pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink)),
            ),
          ]),
        );

    final photoWidget = pw.Container(
      width: 180,
      height: 180,
      decoration: pw.BoxDecoration(
        color: _track,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: photo == null
          ? pw.Center(
              child: pw.Text('Image introuvable',
                  style: const pw.TextStyle(fontSize: 10, color: _inkSoft)))
          : pw.ClipRRect(
              horizontalRadius: 12,
              verticalRadius: 12,
              child: pw.Image(photo, fit: pw.BoxFit.cover),
            ),
    );

    final summary = pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('RÉSULTAT DE L’ANALYSE',
              style: pw.TextStyle(
                  fontSize: 8.5,
                  letterSpacing: 0.8,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkSoft)),
          pw.SizedBox(height: 4),
          pw.Text(c.label,
              style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: catColor)),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
                color: catSoft, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Text(sheet.summary,
                style: pw.TextStyle(fontSize: 9.5, color: catColor)),
          ),
          pw.SizedBox(height: 10),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('${(o.score * 100).round()} %',
                style: pw.TextStyle(
                    fontSize: 26,
                    fontWeight: pw.FontWeight.bold,
                    color: _forest)),
            pw.SizedBox(width: 6),
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 5),
              child: pw.Text('de confiance',
                  style: const pw.TextStyle(fontSize: 10, color: _inkSoft)),
            ),
          ]),
          pw.SizedBox(height: 4),
          infoRow('Méthode', 'Modèle IA embarqué (hors ligne)'),
          if (o.inferenceMs != null) infoRow('Durée', '${o.inferenceMs} ms'),
          infoRow('Référence', '#${o.id}'),
        ],
      ),
    );

    doc.addPage(pw.MultiPage(
      theme: theme,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Text('PlantDoctor AI · Fiche d’observation',
                  style: const pw.TextStyle(fontSize: 8.5, color: _inkSoft)),
            ),
      footer: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _line, width: 0.8))),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Text(
                'Résultat indicatif et descriptif : il ne remplace pas l’avis d’un professionnel (technicien agricole, agronome).',
                style: const pw.TextStyle(fontSize: 7.5, color: _inkSoft)),
          ),
          pw.SizedBox(width: 10),
          pw.Text('Page ${context.pageNumber} / ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 7.5, color: _inkSoft)),
        ]),
      ),
      build: (context) => [
        // Bandeau
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pw.BoxDecoration(
              color: _forest, borderRadius: pw.BorderRadius.circular(12)),
          child: pw.Row(children: [
            pw.Image(logo, width: 34, height: 34),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('PlantDoctor AI',
                      style: pw.TextStyle(
                          fontSize: 15,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white)),
                  pw.Text('Fiche d’observation de feuille',
                      style: const pw.TextStyle(
                          fontSize: 9.5, color: _leafSurface)),
                ],
              ),
            ),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text(formatDay(o.date),
                  style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white)),
              pw.Text(formatDateTime(o.date).split(' à ').last,
                  style: const pw.TextStyle(fontSize: 9, color: _leafSurface)),
            ]),
          ]),
        ),
        pw.SizedBox(height: 16),
        // Photo + résultat
        box(
          pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [photoWidget, pw.SizedBox(width: 16), summary]),
        ),
        if (result.isLowConfidence) ...[
          pw.SizedBox(height: 8),
          box(
            pw.Text(
                'Confiance faible : le résultat est peu fiable. Reprendre une photo nette, en lumière naturelle.',
                style: const pw.TextStyle(fontSize: 9.5, color: _sandInk)),
            color: _sand,
            border: _sand,
          ),
        ],
        pw.SizedBox(height: 8),
        box(pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            sectionTitle('Ce que l’on observe'),
            pw.Text(sheet.summary,
                style: const pw.TextStyle(fontSize: 10, color: _ink)),
            bullets(sheet.visibleSymptoms, catColor),
          ],
        )),
        pw.SizedBox(height: 8),
        box(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              sectionTitle('Pour mieux observer'),
              bullets(sheet.verificationTips, _forest, color: _forestDeep),
            ],
          ),
          color: _leafSurface,
          border: _leafSurface,
        ),
        pw.SizedBox(height: 8),
        // « À savoir » et note côte à côte : le bloc ne se coupe pas
        // entre deux pages.
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            flex: 3,
            child: box(pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                sectionTitle('À savoir'),
                bullets(sheet.limits, _inkSoft),
              ],
            )),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            flex: 2,
            child: box(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  sectionTitle('Note personnelle'),
                  pw.Text(o.notes.isEmpty ? 'Aucune note.' : o.notes,
                      style: pw.TextStyle(
                          fontSize: 10,
                          color: o.notes.isEmpty ? _inkSoft : _ink)),
                ],
              ),
              color: _paper,
            ),
          ),
        ]),
      ],
    ));

    return doc.save();
  }

  /// Enregistre le PDF dans « Téléchargements » (Android) ou, à défaut,
  /// dans le dossier de l'application. Renvoie le chemin du fichier.
  static Future<String> saveToDownloads(Uint8List bytes, String name) async {
    final candidates = <Directory>[];
    if (Platform.isAndroid) {
      candidates.add(Directory('/storage/emulated/0/Download'));
    } else {
      final d = await getDownloadsDirectory();
      if (d != null) candidates.add(d);
    }
    candidates.add(await getApplicationDocumentsDirectory());
    for (final dir in candidates) {
      try {
        if (!await dir.exists()) await dir.create(recursive: true);
        final f = File('${dir.path}/$name');
        await f.writeAsBytes(bytes, flush: true);
        return f.path;
      } catch (_) {
        // Dossier non accessible : on essaie le suivant.
      }
    }
    throw const FileSystemException('Enregistrement du PDF impossible');
  }

  /// Ouvre la feuille de partage du système (WhatsApp, e-mail, Drive…).
  static Future<void> share(Uint8List bytes, String name) =>
      Printing.sharePdf(bytes: bytes, filename: name);

  /// Ouvre la boîte d'impression (« Enregistrer au format PDF » possible).
  static Future<void> printDoc(Uint8List bytes, String name) =>
      Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
}
