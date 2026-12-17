import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Jauge circulaire animée (score fictif ou confiance du modèle).
class ScoreGauge extends StatelessWidget {
  final double value;
  final Color color;
  final String caption;
  final double size;
  const ScoreGauge(
      {super.key,
      required this.value,
      required this.color,
      required this.caption,
      this.size = 112});

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _GaugePainter(v, color, track),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(v * 100).round()} %',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: color)),
                Text(caption,
                    style: Theme.of(context).textTheme.labelSmall,
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double v;
  final Color color, track;
  _GaugePainter(this.v, this.color, this.track);

  @override
  void paint(Canvas canvas, Size s) {
    const stroke = 10.0;
    final rect = Offset.zero & s;
    final r = rect.deflate(stroke / 2);
    const start = math.pi * 0.75, sweep = math.pi * 1.5;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, start, sweep, false, p..color = track);
    canvas.drawArc(r, start, sweep * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_GaugePainter o) =>
      o.v != v || o.color != color || o.track != track;
}
