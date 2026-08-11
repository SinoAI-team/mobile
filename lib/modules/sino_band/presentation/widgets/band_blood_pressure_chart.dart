import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/chart_selection_overlay.dart';
import 'package:sinoai/utils/text_styles.dart';

class BandBloodPressureChart extends StatefulWidget {
  const BandBloodPressureChart({
    super.key,
    required this.systolic,
    required this.diastolic,
    required this.systolicLabel,
    required this.diastolicLabel,
    this.sampleTimes = const <DateTime>[],
    this.height = 170,
  });

  final List<double> systolic;
  final List<double> diastolic;
  final String systolicLabel;
  final String diastolicLabel;
  final List<DateTime> sampleTimes;
  final double height;

  @override
  State<BandBloodPressureChart> createState() => _BandBloodPressureChartState();
}

class _BandBloodPressureChartState extends State<BandBloodPressureChart> {
  int? _selectedIndex;

  int get _sampleCount {
    if (widget.systolic.isEmpty) return widget.diastolic.length;
    if (widget.diastolic.isEmpty) return widget.systolic.length;
    return math.min(widget.systolic.length, widget.diastolic.length);
  }

  @override
  void didUpdateWidget(covariant BandBloodPressureChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.systolic, widget.systolic) ||
        !listEquals(oldWidget.diastolic, widget.diastolic) ||
        !listEquals(oldWidget.sampleTimes, widget.sampleTimes)) {
      _selectedIndex = null;
    }
  }

  void _selectNearest(double localX, double chartWidth) {
    final sampleCount = _sampleCount;
    if (chartWidth <= 0 || sampleCount == 0) return;
    final index = sampleCount == 1
        ? 0
        : ((localX / chartWidth) * (sampleCount - 1))
              .round()
              .clamp(0, sampleCount - 1)
              .toInt();
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  String _selectionLabel(int index) {
    final values = <String>[
      if (index < widget.systolic.length) _format(widget.systolic[index]),
      if (index < widget.diastolic.length) _format(widget.diastolic[index]),
    ];
    final valueLabel = values.join('/');
    if (index >= widget.sampleTimes.length) return valueLabel;
    final timeLabel = DateFormat(
      'HH:mm',
    ).format(widget.sampleTimes[index].toLocal());
    return '$timeLabel • $valueLabel';
  }

  String _format(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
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
                  'band-blood-pressure-chart-selection',
                ),
                label: selectionLabel,
                liveRegion: selectionLabel != null,
                child: GestureDetector(
                  key: const ValueKey<String>(
                    'band-blood-pressure-chart-touch-area',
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
                    painter: _BloodPressurePainter(
                      systolic: widget.systolic,
                      diastolic: widget.diastolic,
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
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _Legend(color: bandWarning, label: widget.systolicLabel),
            const SizedBox(width: 18),
            _Legend(color: bandPurple, label: widget.diastolicLabel),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.descriptionLRegular(
            context,
          ).copyWith(color: stormGrey),
        ),
      ],
    );
  }
}

class _BloodPressurePainter extends CustomPainter {
  const _BloodPressurePainter({
    required this.systolic,
    required this.diastolic,
    required this.textDirection,
    this.selectedIndex,
    this.selectedLabel,
  });

  final List<double> systolic;
  final List<double> diastolic;
  final ui.TextDirection textDirection;
  final int? selectedIndex;
  final String? selectedLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final all = <double>[...systolic, ...diastolic];
    if (all.isEmpty) return;
    var minimum = all.reduce(math.min);
    var maximum = all.reduce(math.max);
    if ((maximum - minimum).abs() < 1) {
      minimum -= 1;
      maximum += 1;
    }
    final padding = (maximum - minimum) * 0.12;
    minimum -= padding;
    maximum += padding;

    final guidePaint = Paint()
      ..color = zircon
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final y = size.height * index / 3;
      canvas.drawLine(
        Offset.zero.translate(0, y),
        Offset(size.width, y),
        guidePaint,
      );
    }
    _drawSeries(canvas, size, systolic, minimum, maximum, bandWarning);
    _drawSeries(canvas, size, diastolic, minimum, maximum, bandPurple);

    final selected = selectedIndex;
    final label = selectedLabel;
    if (selected == null || label == null) return;
    final markers = <ChartSelectionMarker>[
      if (selected < systolic.length)
        ChartSelectionMarker(
          offset: _offsetAt(size, systolic, selected, minimum, maximum),
          color: bandWarning,
        ),
      if (selected < diastolic.length)
        ChartSelectionMarker(
          offset: _offsetAt(size, diastolic, selected, minimum, maximum),
          color: bandPurple,
        ),
    ];
    if (markers.isEmpty) return;
    paintChartSelection(
      canvas,
      size,
      x: markers.first.offset.dx,
      label: label,
      color: bandWarning,
      textDirection: textDirection,
      markers: markers,
    );
  }

  void _drawSeries(
    Canvas canvas,
    Size size,
    List<double> values,
    double minimum,
    double maximum,
    Color color,
  ) {
    if (values.isEmpty) return;
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final point = _offsetAt(size, values, index, minimum, maximum);
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    if (values.length == 1) {
      final y = _offsetAt(size, values, 0, minimum, maximum).dy;
      path
        ..moveTo(0, y)
        ..lineTo(size.width, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  Offset _offsetAt(
    Size size,
    List<double> values,
    int index,
    double minimum,
    double maximum,
  ) {
    final x = values.length == 1
        ? size.width / 2
        : size.width * index / (values.length - 1);
    final y =
        size.height * (1 - (values[index] - minimum) / (maximum - minimum));
    return Offset(x, y);
  }

  @override
  bool shouldRepaint(_BloodPressurePainter oldDelegate) =>
      oldDelegate.systolic != systolic ||
      oldDelegate.diastolic != diastolic ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.selectedLabel != selectedLabel ||
      oldDelegate.textDirection != textDirection;
}
