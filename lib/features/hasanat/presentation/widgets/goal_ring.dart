import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Today's hasanat against the ring goal. Past full, a gold arc runs on;
/// from twice the goal the centre reads "Goal ×N".
class GoalRing extends StatelessWidget {
  const GoalRing({
    super.key,
    required this.value,
    required this.goal,
    this.size = 84,
  });

  final int value;
  final int goal;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = goal <= 0 ? 0.0 : value / goal;
    final times = ratio.floor();
    final label = times >= 2 ? 'Goal ×$times' : '${(ratio * 100).floor()}%';
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          ratio: ratio,
          track: scheme.primary.withValues(alpha: 0.15),
          fill: scheme.primary,
          over: scheme.secondary,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.ratio,
    required this.track,
    required this.fill,
    required this.over,
  });

  final double ratio;
  final Color track;
  final Color fill;
  final Color over;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint paint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint(track));
    if (ratio <= 0) return;
    canvas.drawArc(
      rect,
      start,
      2 * math.pi * ratio.clamp(0, 1),
      false,
      paint(fill),
    );
    if (ratio > 1) {
      final rest = ratio - ratio.floor();
      final sweep = rest == 0 ? 1.0 : rest;
      canvas.drawArc(rect, start, 2 * math.pi * sweep, false, paint(over));
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.ratio != ratio ||
      old.track != track ||
      old.fill != fill ||
      old.over != over;
}
