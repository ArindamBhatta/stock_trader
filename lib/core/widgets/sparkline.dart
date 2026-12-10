import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A price line with a soft gradient fill underneath. Used small in list
/// rows and large on the stock details chart.
///
/// Painting only; it holds no state. The parent rebuilds it with new points
/// when its stock ticks, and [CustomPainter.shouldRepaint] skips repaints
/// when nothing changed.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.points,
    required this.color,
    this.strokeWidth = 1.6,
    this.baseline,
    this.showLastDot = false,
  });

  /// Prices, oldest first.
  final List<int> points;
  final Color color;
  final double strokeWidth;

  /// Optional reference price (e.g. previous close), drawn dashed.
  final int? baseline;

  /// Marks the latest price with a dot.
  final bool showLastDot;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _SparklinePainter(
          points: points,
          color: color,
          strokeWidth: strokeWidth,
          baseline: baseline,
          showLastDot: showLastDot,
          baselineColor: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.points,
    required this.color,
    required this.strokeWidth,
    required this.baseline,
    required this.showLastDot,
    required this.baselineColor,
  });

  final List<int> points;
  final Color color;
  final double strokeWidth;
  final int? baseline;
  final bool showLastDot;
  final Color baselineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.isEmpty) return;

    var lo = points.reduce(math.min);
    var hi = points.reduce(math.max);
    if (baseline != null) {
      lo = math.min(lo, baseline!);
      hi = math.max(hi, baseline!);
    }
    final range = hi - lo;
    // Small vertical margin so the stroke is not clipped at the extremes.
    final pad = strokeWidth * 2 + (showLastDot ? 4 : 0);
    final height = size.height - pad * 2;
    double yOf(int price) => range == 0
        ? size.height / 2
        : pad + height - (price - lo) / range * height;

    // A single point is drawn as a flat line so the row is not empty.
    final series = points.length == 1 ? [points.first, points.first] : points;
    final dx = size.width / (series.length - 1);

    final line = Path()..moveTo(0, yOf(series.first));
    for (var i = 1; i < series.length; i++) {
      line.lineTo(i * dx, yOf(series[i]));
    }

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );

    if (baseline != null) {
      final y = yOf(baseline!);
      final dash = Paint()
        ..color = baselineColor.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, size.width), y),
          dash,
        );
      }
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    if (showLastDot) {
      final last = Offset(size.width, yOf(series.last));
      canvas
        ..drawCircle(last, 7, Paint()..color = color.withValues(alpha: 0.2))
        ..drawCircle(last, 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      !identical(old.points, points) ||
      old.color != color ||
      old.baseline != baseline ||
      old.strokeWidth != strokeWidth ||
      old.showLastDot != showLastDot ||
      old.baselineColor != baselineColor;
}
