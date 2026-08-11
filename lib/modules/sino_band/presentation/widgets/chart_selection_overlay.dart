import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart' show black, white;

class ChartSelectionMarker {
  const ChartSelectionMarker({required this.offset, required this.color});

  final Offset offset;
  final Color color;
}

void paintChartSelection(
  Canvas canvas,
  Size size, {
  required double x,
  required String label,
  required Color color,
  required ui.TextDirection textDirection,
  required List<ChartSelectionMarker> markers,
}) {
  if (size.width <= 0 || size.height <= 0) return;

  canvas.drawLine(
    Offset(x, 0),
    Offset(x, size.height),
    Paint()
      ..color = color.withValues(alpha: 0.42)
      ..strokeWidth = 1.5,
  );
  for (final marker in markers) {
    canvas.drawCircle(marker.offset, 6, Paint()..color = white);
    canvas.drawCircle(marker.offset, 4, Paint()..color = marker.color);
  }

  const horizontalPadding = 8.0;
  const verticalPadding = 5.0;
  const gap = 9.0;
  const edge = 4.0;
  final textPainter = TextPainter(
    text: TextSpan(
      text: label,
      style: const TextStyle(
        color: black,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: textDirection,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: math.max(1, size.width - (horizontalPadding + edge) * 2));
  final bubbleSize = Size(
    textPainter.width + horizontalPadding * 2,
    textPainter.height + verticalPadding * 2,
  );
  final left = (x - bubbleSize.width / 2)
      .clamp(edge, math.max(edge, size.width - bubbleSize.width - edge))
      .toDouble();
  final anchorY = markers.isEmpty
      ? size.height / 2
      : markers.map((marker) => marker.offset.dy).reduce(math.min);
  var top = anchorY - bubbleSize.height - gap;
  if (top < edge) {
    final lowestMarker = markers.isEmpty
        ? anchorY
        : markers.map((marker) => marker.offset.dy).reduce(math.max);
    top = lowestMarker + gap;
  }
  top = top
      .clamp(edge, math.max(edge, size.height - bubbleSize.height - edge))
      .toDouble();
  final bubble = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, bubbleSize.width, bubbleSize.height),
    const Radius.circular(8),
  );
  canvas.drawRRect(
    bubble.shift(const Offset(0, 2)),
    Paint()..color = black.withValues(alpha: 0.12),
  );
  canvas.drawRRect(bubble, Paint()..color = white);
  canvas.drawRRect(
    bubble,
    Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
  textPainter.paint(
    canvas,
    Offset(left + horizontalPadding, top + verticalPadding),
  );
}
