import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:share_plus/share_plus.dart';

import '../models/analysis_result.dart';
import '../models/leaf_category.dart';

/// Partage de la fiche (WhatsApp, e-mail, etc.) : photo + catégorie + score.
class ShareService {
  static String shareText(AnalysisResult r, {String? leafName}) {
    return [
      'PlantDoctor AI : ${r.category.label}',
      'Confiance : ${(r.score * 100).round()} %',
      if (leafName != null) leafName,
    ].join('\n');
  }

  static Future<void> shareResult({
    required AnalysisResult result,
    String? photoPath,
    String? assetPath,
    String? leafName,
  }) async {
    final files = <XFile>[];
    if (!kIsWeb && photoPath != null) {
      files.add(XFile(photoPath, mimeType: 'image/jpeg'));
    } else if (assetPath != null) {
      final data = await rootBundle.load(assetPath);
      files.add(XFile.fromData(data.buffer.asUint8List(),
          mimeType: 'image/jpeg', name: assetPath.split('/').last));
    }
    await SharePlus.instance.share(ShareParams(
      text: shareText(result, leafName: leafName),
      subject: 'Analyse PlantDoctor AI',
      files: files.isEmpty ? null : files,
    ));
  }
}
