import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Affiche une image de feuille (asset ou fichier) avec une image de
/// remplacement si elle est manquante ou illisible.
class LeafImage extends StatelessWidget {
  final String? assetPath;
  final String? filePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius borderRadius;

  const LeafImage({
    super.key,
    this.assetPath,
    this.filePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (filePath != null && kIsWeb) {
      child = Image.network(filePath!,
          width: width, height: height, fit: fit, errorBuilder: _error);
    } else if (filePath != null) {
      child = Image.file(File(filePath!),
          width: width, height: height, fit: fit, errorBuilder: _error);
    } else if (assetPath != null) {
      child = Image.asset(assetPath!,
          width: width, height: height, fit: fit, errorBuilder: _error);
    } else {
      child = _placeholder(context);
    }
    return ClipRRect(borderRadius: borderRadius, child: child);
  }

  Widget _error(BuildContext context, Object error, StackTrace? stack) =>
      _placeholder(context);

  Widget _placeholder(BuildContext context) => Container(
        key: const Key('missing-image'),
        width: width,
        height: height,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(4),
        // FittedBox : reste lisible même dans une petite vignette.
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined),
              SizedBox(height: 4),
              Text('Image introuvable', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );
}
