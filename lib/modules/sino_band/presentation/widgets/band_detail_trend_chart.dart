import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/chart_selection_overlay.dart';
import 'package:sinoai/utils/text_styles.dart';

class BandDetailTrendChart extends StatefulWidget {
  const BandDetailTrendChart({
    super.key,
    required this.points,
    required this.color,
    required this.noDataText,
    this.height = 150,
    this.unit,
  });

  final List<BandTrendPoint> points;
  final Color color;
  final String noDataText;
  final double height;
  final String? unit;

  @override
  State<BandDetailTrendChart> createState() => _BandDetailTrendChartState();
}

class _BandDetailTrendChartState extends State<BandDetailTrendChart> {
  static const _horizontalPadding = 6.0;
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant BandDetailTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.points, widget.points)) {
      _selectedIndex = null;
    }
  }

  void _selectNearest(double localX, double chartWidth) {
    if (chartWidth <= 0 || widget.points.isEmpty) return;
    final drawableWidth = math.max(1, chartWidth - _horizontalPadding * 2);
    final normalized = ((localX - _horizontalPadding) / drawableWidth).clamp(
      0.0,
      1.0,
    );
    final index = widget.points.length == 1
        ? 0
        : (normalized * (widget.points.length - 1)).round();
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  String _selectionLabel(int index) {
    final point = widget.points[index];
    final primary = _format(point.value);
    final secondary = point.secondaryValue;
    final valueLabel = secondary == null
        ? primary
        : '$primary/${_format(secondary)}';
    final unit = widget.unit?.trim() ?? '';
    final valueWithUnit = unit.isEmpty ? valueLabel : '$valueLabel $unit';
    return '${_shortDate(point.date)} • $valueWithUnit';
  }

  String _format(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            widget.noDataText,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
        ),
      );
    }
    return Column(
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final selectionLabel = _selectedIndex == null
                  ? null
                  : _selectionLabel(_selectedIndex!);
              return Semantics(
                key: const ValueKey<String>(
                  'band-detail-trend-chart-selection',
                ),
                label: selectionLabel,
                liveRegion: selectionLabel != null,
                child: GestureDetector(
                  key: const ValueKey<String>(
                    'band-detail-trend-chart-touch-area',
                  ),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _selectNearest(
                    details.localPosition.dx,
                    constraints.maxWidth,
                  ),
                  onHorizontalDragStart: (details) => _selectNearest(
                    details.localPosition.dx,
                    constraints.maxWidth,
                  ),
                  onHorizontalDragUpdate: (details) => _selectNearest(
                    details.localPosition.dx,
                    constraints.maxWidth,
                  ),
                  child: CustomPaint(
                    painter: _BandTrendPainter(
                      points: widget.points,
                      color: widget.color,
                      selectedIndex: _selectedIndex,
                      selectedLabel: selectionLabel,
                      textDirection: Directionality.of(context),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              _shortDate(widget.points.first.date),
              style: _dateStyle(context),
            ),
            if (widget.points.length > 1)
              Text(
                _shortDate(widget.points.last.date),
                style: _dateStyle(context),
              ),
          ],
        ),
      ],
    );
  }

  static String _shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';

  static TextStyle _dateStyle(BuildContext context) =>
      AppTextStyles.descriptionLRegular(context).copyWith(color: stormGrey);
}

class _BandTrendPainter extends CustomPainter {
  const _BandTrendPainter({
    required this.points,
    required this.color,
    required this.textDirection,
    this.selectedIndex,
    this.selectedLabel,
  });

  final List<BandTrendPoint> points;
  final Color color;
  final ui.TextDirection textDirection;
  final int? selectedIndex;
  final String? selectedLabel;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalPadding = 6.0;
    const verticalPadding = 8.0;
    final chartWidth = math.max(0, size.width - horizontalPadding * 2);
    final chartHeight = math.max(0, size.height - verticalPadding * 2);
    final values = points.map((point) => point.value).toList();
    var minimum = values.reduce(math.min);
    var maximum = values.reduce(math.max);
    if ((maximum - minimum).abs() < 0.001) {
      minimum -= 1;
      maximum += 1;
    }
    final range = maximum - minimum;

    final guidePaint = Paint()
      ..color = zircon
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final y = verticalPadding + chartHeight * index / 3;
      canvas.drawLine(
        Offset(horizontalPadding, y),
        Offset(size.width - horizontalPadding, y),
        guidePaint,
      );
    }

    Offset offsetAt(int index) {
      final x = points.length == 1
          ? size.width / 2
          : horizontalPadding + chartWidth * index / (points.length - 1);
      final y =
          verticalPadding +
          chartHeight * (1 - (points[index].value - minimum) / range);
      return Offset(x, y);
    }

    final linePath = Path();
    for (var index = 0; index < points.length; index++) {
      final point = offsetAt(index);
      if (index == 0) {
        linePath.moveTo(point.dx, point.dy);
      } else {
        linePath.lineTo(point.dx, point.dy);
      }
    }
    if (points.length == 1) {
      final point = offsetAt(0);
      linePath
        ..moveTo(horizontalPadding, point.dy)
        ..lineTo(size.width - horizontalPadding, point.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width - horizontalPadding, size.height - verticalPadding)
      ..lineTo(horizontalPadding, size.height - verticalPadding)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: 0.20),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var index = 0; index < points.length; index++) {
      final point = offsetAt(index);
      canvas.drawCircle(point, 5, Paint()..color = white);
      canvas.drawCircle(point, 3.2, Paint()..color = color);
    }

    final selected = selectedIndex;
    final label = selectedLabel;
    if (selected == null || label == null || selected >= points.length) return;
    final selectedPoint = offsetAt(selected);
    paintChartSelection(
      canvas,
      size,
      x: selectedPoint.dx,
      label: label,
      color: color,
      textDirection: textDirection,
      markers: <ChartSelectionMarker>[
        ChartSelectionMarker(offset: selectedPoint, color: color),
      ],
    );
  }

  @override
  bool shouldRepaint(_BandTrendPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.selectedLabel != selectedLabel ||
      oldDelegate.textDirection != textDirection;
}
