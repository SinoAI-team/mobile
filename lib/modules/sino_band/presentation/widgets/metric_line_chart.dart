import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart'
    show dividerGrey, stormGrey, zircon;
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/app_logo_loader.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/chart_selection_overlay.dart';
import 'package:sinoai/utils/text_styles.dart';

/// A lightweight line chart for a metric's recent samples, with a soft filled
/// area, rounded line, and 3 horizontal guide lines (min/mid/max). Empty-state
/// aware. Tap or drag horizontally to inspect the nearest sample.
/// See docs/sino_band/05-ui-screens.md.
class MetricLineChart extends StatefulWidget {
  const MetricLineChart({
    super.key,
    required this.samples,
    required this.color,
    this.height = 160,
    this.minLabel,
    this.maxLabel,
    this.unit,
    this.sampleTimes = const <DateTime>[],
    required this.isMeasuring,
  });

  final List<double> samples;
  final Color color;
  final double height;
  final String? minLabel;
  final String? maxLabel;
  final String? unit;
  final List<DateTime> sampleTimes;

  /// Whether an active native measurement is warming up this chart. A connected
  /// device alone is not enough to show measurement progress.
  final bool isMeasuring;

  @override
  State<MetricLineChart> createState() => _MetricLineChartState();
}

class _MetricLineChartState extends State<MetricLineChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant MetricLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.samples, widget.samples) ||
        !listEquals(oldWidget.sampleTimes, widget.sampleTimes)) {
      _selectedIndex = null;
    }
  }

  void _selectNearest(double localX, double chartWidth) {
    if (chartWidth <= 0 || widget.samples.isEmpty) return;
    final index = widget.samples.length == 1
        ? 0
        : ((localX / chartWidth) * (widget.samples.length - 1))
              .round()
              .clamp(0, widget.samples.length - 1)
              .toInt();
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  String _selectionLabel(int index) {
    final value = widget.samples[index];
    final valueLabel = value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
    final unit = widget.unit?.trim() ?? '';
    final valueWithUnit = unit.isEmpty ? valueLabel : '$valueLabel $unit';
    if (index >= widget.sampleTimes.length) return valueWithUnit;
    final measuredAt = widget.sampleTimes[index].toLocal();
    final first = widget.sampleTimes.first.toLocal();
    final last = widget.sampleTimes.last.toLocal();
    final spansMultipleDays = !_isSameDay(first, last);
    final timeLabel = DateFormat(
      spansMultipleDays ? 'dd/MM HH:mm' : 'HH:mm',
    ).format(measuredAt);
    return '$timeLabel • $valueWithUnit';
  }

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  @override
  Widget build(BuildContext context) {
    // Active measurement still warming up → the single measuring indicator.
    // Otherwise an empty chart is a calm no-data state.
    if (widget.samples.isEmpty ||
        (widget.isMeasuring && widget.samples.length < 2)) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.isMeasuring) ...[
                const AppLogoLoader(size: 26),
                const SizedBox(height: 12),
                Text(
                  AppLocaleKeys.sino_band.detailMeasuring.tr(),
                  style: AppTextStyles.bodySRegular(
                    context,
                  ).copyWith(color: stormGrey, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  AppLocaleKeys.sino_band.detailMeasuringHint.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.descriptionMRegular(
                    context,
                  ).copyWith(color: stormGrey),
                ),
              ] else ...[
                const Icon(Icons.show_chart, size: 26, color: dividerGrey),
                const SizedBox(height: 8),
                Text(
                  AppLocaleKeys.sino_band.historyNoData.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.descriptionLRegular(
                    context,
                  ).copyWith(color: stormGrey),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final selectionLabel = _selectedIndex == null
                    ? null
                    : _selectionLabel(_selectedIndex!);
                return Semantics(
                  key: const ValueKey<String>('metric-line-chart-selection'),
                  label: selectionLabel,
                  liveRegion: selectionLabel != null,
                  child: GestureDetector(
                    key: const ValueKey<String>('metric-line-chart-touch-area'),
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
                    // Pulse the latest-point halo each time a new sample lands.
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(widget.samples.length),
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1100),
                      builder: (_, t, _) => CustomPaint(
                        painter: _LinePainter(
                          samples: widget.samples,
                          color: widget.color,
                          pulse: t,
                          selectedIndex: _selectedIndex,
                          selectedLabel: selectionLabel,
                          textDirection: Directionality.of(context),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.minLabel != null || widget.maxLabel != null) ...[
            const SizedBox(width: 6),
            SizedBox(
              width: 34,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.maxLabel ?? '', style: _axisStyle(context)),
                  Text(widget.minLabel ?? '', style: _axisStyle(context)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  TextStyle _axisStyle(BuildContext context) =>
      AppTextStyles.descriptionMRegular(context).copyWith(color: stormGrey);
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.samples,
    required this.color,
    required this.textDirection,
    this.pulse = 1,
    this.selectedIndex,
    this.selectedLabel,
  });

  final List<double> samples;
  final Color color;
  final ui.TextDirection textDirection;
  final int? selectedIndex;
  final String? selectedLabel;

  /// 0→1 progress of the latest-sample halo pulse.
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = samples.reduce((a, b) => a < b ? a : b);
    var hi = samples.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 1) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.1;
    lo -= pad;
    hi += pad;

    // Guide lines.
    final guide = Paint()
      ..color = zircon
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), guide);
    }

    // A lone reading (common in history) has no span to spread across — pin it
    // to the right edge so it reads as "the latest value" rather than dividing
    // by zero.
    double x(int i) => samples.length == 1
        ? size.width
        : size.width * i / (samples.length - 1);
    double y(double v) => size.height * (1 - (v - lo) / (hi - lo));

    final path = Path();
    if (samples.length == 1) {
      // Draw the lone reading as a flat line across the width.
      final yv = y(samples[0]);
      path.moveTo(0, yv);
      path.lineTo(size.width, yv);
    } else {
      path.moveTo(x(0), y(samples[0]));
      for (var i = 1; i < samples.length; i++) {
        path.lineTo(x(i), y(samples[i]));
      }
    }

    // Filled area under the line.
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.10));

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // Latest point: expanding halo (pulse) + solid dot.
    final last = Offset(x(samples.length - 1), y(samples.last));
    canvas.drawCircle(
      last,
      3.5 + pulse * 9,
      Paint()..color = color.withValues(alpha: (1 - pulse) * 0.35),
    );
    canvas.drawCircle(last, 3.5, Paint()..color = color);

    final selected = selectedIndex;
    final label = selectedLabel;
    if (selected == null || label == null || selected >= samples.length) return;

    final selectedPoint = Offset(x(selected), y(samples[selected]));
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
  bool shouldRepaint(_LinePainter old) =>
      old.samples != samples ||
      old.color != color ||
      old.pulse != pulse ||
      old.selectedIndex != selectedIndex ||
      old.selectedLabel != selectedLabel ||
      old.textDirection != textDirection;
}
