import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One ring of the health gauge: a metric's progress toward its goal.
class GaugeRing {
  const GaugeRing({required this.progress, required this.color});

  /// 0..1 of the daily goal.
  final double progress;
  final Color color;
}

/// The Sino Band "Sog'liq" gauge — three concentric 180° rings (outer → inner),
/// each showing one activity metric's progress: a bright achieved arc with a
/// rounded cap over a light "remaining" track. Matches the design reference.
class HealthRainbowGauge extends StatelessWidget {
  const HealthRainbowGauge({super.key, required this.rings, this.centerChild});

  /// Outer → inner. Typically [calories, steps, distance].
  final List<GaugeRing> rings;
  final Widget? centerChild;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 2,
      // Fill animation: rings sweep 0 → their value on first appearance.
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) =>
            CustomPaint(painter: _RingsPainter(rings, t), child: child),
        child: centerChild == null
            ? const SizedBox.shrink()
            : Align(alignment: const Alignment(0, 0.6), child: centerChild),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.rings, this.t);

  final List<GaugeRing> rings;

  /// Animation multiplier in [0, 1] driving the fill sweep.
  final double t;

  static const double _stroke = 22;
  static const double _gap = 9;

  @override
  void paint(Canvas canvas, Size size) {
    const half = _stroke / 2;
    final center = Offset(size.width / 2, size.height - half);
    final maxR = math.min((size.width - _stroke) / 2, size.height - _stroke);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    final shadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    for (var i = 0; i < rings.length; i++) {
      final r = maxR - i * (_stroke + _gap);
      if (r <= half) break;
      final rect = Rect.fromCircle(center: center, radius: r);
      final ring = rings[i];

      // Light "remaining" track across the whole semicircle.
      track.color = ring.color.withValues(alpha: 0.16);
      canvas.drawArc(rect, math.pi, math.pi, false, track);

      // Bright achieved arc (scaled by the fill-animation multiplier).
      final sweep = math.pi * ring.progress.clamp(0.0, 1.0) * t;
      if (sweep > 0.001) {
        shadowPaint.color = ring.color.withValues(alpha: 0.4);
        canvas.drawArc(rect, math.pi, sweep, false, shadowPaint);

        fill.color = ring.color;
        canvas.drawArc(rect, math.pi, sweep, false, fill);
      }
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) {
    if (old.t != t || old.rings.length != rings.length) return true;
    for (var i = 0; i < rings.length; i++) {
      if (old.rings[i].progress != rings[i].progress ||
          old.rings[i].color != rings[i].color) {
        return true;
      }
    }
    return false;
  }
}
