import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Small line chart with optional soft fill and dots. No packages needed.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final bool fill;
  final bool showDots;
  final double? height;

  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.fill = false,
    this.showDots = true,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          fill: fill,
          showDots: showDots,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final bool fill;
  final bool showDots;

  _SparklinePainter({
    required this.values,
    required this.color,
    required this.fill,
    required this.showDots,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;

    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);

    const pad = 4.0;
    final dx = (size.width - pad * 2) / (values.length - 1);
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          pad + dx * i,
          pad + (size.height - pad * 2) * (1 - (values[i] - minV) / range),
        ),
    ];

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }

    if (fill) {
      final area = Path.from(line)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: 0.14),
      );
    }

    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    if (showDots) {
      final dot = Paint()..color = color;
      for (final p in points) {
        canvas.drawCircle(p, 2.2, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.values != values ||
      old.color != color ||
      old.fill != fill ||
      old.showDots != showDots;
}
