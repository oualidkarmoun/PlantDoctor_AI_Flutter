import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../models/plant_observation.dart';
import '../services/pdf_report_service.dart';
import '../widgets/pd_ui.dart';

/// Aperçu du rapport PDF, avec téléchargement, partage et impression.
class PdfPreviewScreen extends StatefulWidget {
  final PlantObservation observation;
  const PdfPreviewScreen({super.key, required this.observation});

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  late final Future<Uint8List> _bytes =
      PdfReportService.build(widget.observation);
  late final String _name = PdfReportService.fileName(widget.observation);
  bool _busy = false;

  Future<void> _guard(Future<void> Function(Uint8List bytes) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action(await _bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Action impossible : $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() => _guard((bytes) async {
        final path = await PdfReportService.saveToDownloads(bytes, _name);
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        final inDownloads = path.contains('/Download');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(inDownloads
              ? 'PDF enregistré dans Téléchargements :\n$_name'
              : 'PDF enregistré :\n$path'),
          action: SnackBarAction(
              label: 'Partager',
              onPressed: () => PdfReportService.share(bytes, _name)),
        ));
      });

  Future<void> _share() =>
      _guard((bytes) => PdfReportService.share(bytes, _name));

  Future<void> _print() =>
      _guard((bytes) => PdfReportService.printDoc(bytes, _name));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: PdTopBar(
        title: 'Rapport PDF',
        back: true,
        actions: [
          PdRoundButton(
            icon: Icons.print_outlined,
            tooltip: 'Imprimer',
            onPressed: _busy ? null : _print,
          ),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Création du PDF impossible : ${snap.error}',
                    textAlign: TextAlign.center),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final bytes = snap.data!;
          return PdfPreview(
            build: (_) async => bytes,
            pdfFileName: _name,
            useActions: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            scrollViewDecoration:
                BoxDecoration(color: scheme.surfaceContainerHigh),
            pdfPreviewPageDecoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 10,
                    offset: Offset(0, 3)),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: PdBottomAction(
        white: true,
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('pdf-share'),
              icon: const Icon(Icons.share_outlined, size: 19),
              label: const Text('Partager'),
              onPressed: _busy ? null : _share,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              key: const Key('pdf-download'),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.download_rounded, size: 20),
              label: const Text('Télécharger'),
              onPressed: _busy ? null : _download,
            ),
          ),
        ]),
      ),
    );
  }
}
