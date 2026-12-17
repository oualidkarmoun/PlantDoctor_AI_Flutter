import 'package:flutter/material.dart';

/// Barre de score avec étiquette (ex. "Score fictif : 82 %").
class ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final Color? color;
  const ScoreBar(
      {super.key, required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('$pct %', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        // Barre animée de 0 jusqu'à la valeur.
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child:
                LinearProgressIndicator(value: v, minHeight: 8, color: color),
          ),
        ),
      ],
    );
  }
}
