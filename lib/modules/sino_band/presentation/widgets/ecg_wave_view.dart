import 'package:flutter/material.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/ecg_waveform_geometry.dart';

enum EcgTimeAxis { relativeToNow, elapsed }

/// A live single-lead ECG trace drawn on a faint ECG-paper grid.
///
/// Samples are positioned by elapsed time when [sampleRateHz] is available.
/// The newest sample stays at the right edge of a fixed-duration viewport, so
/// receiving a new batch moves the trace instead of squeezing its history.
class EcgWaveView extends StatefulWidget {
  const EcgWaveView({
    super.key,
    required this.samples,
    required this.color,
    this.height = 200,
    this.sampleRateHz,
    this.signalUnit = EcgSignalUnit.adc,
    this.viewportDuration = EcgWaveformGeometry.defaultViewportDuration,
    this.showScaleLabels = true,
    this.timeAxis = EcgTimeAxis.relativeToNow,
    this.timeUnitLabel,
    this.amplitudeUnitLabel,
    this.traceProgress = 1,
  });

  /// Recent waveform samples, oldest first (already windowed by the cubit).
  final List<double> samples;
  final Color color;
  final double height;
  final int? sampleRateHz;
  final EcgSignalUnit signalUnit;
  final Duration viewportDuration;
  final bool showScaleLabels;
  final EcgTimeAxis timeAxis;
  final String? timeUnitLabel;
  final String? amplitudeUnitLabel;
  final double traceProgress;

  @override
  State<EcgWaveView> createState() => _EcgWaveViewState();
}

class _EcgWaveViewState extends State<EcgWaveView> {
  EcgAmplitudeRange? _amplitudeRange;

  @override
  void initState() {
    super.initState();
    _resolveAmplitudeRange(reset: true);
  }

  @override
  void didUpdateWidget(covariant EcgWaveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final startsNewSession =
        widget.samples.isEmpty ||
        widget.signalUnit != oldWidget.signalUnit ||
        widget.samples.length < oldWidget.samples.length;
    _resolveAmplitudeRange(reset: startsNewSession);
  }

  void _resolveAmplitudeRange({required bool reset}) {
    _amplitudeRange = EcgWaveformGeometry.resolveAmplitudeRange(
      samples: widget.samples,
      signalUnit: widget.signalUnit,
      previous: reset ? null : _amplitudeRange,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = EcgWaveformGeometry.layout(
            samples: widget.samples,
            width: constraints.maxWidth,
            height: widget.height,
            sampleRateHz: widget.sampleRateHz,
            signalUnit: widget.signalUnit,
            viewportDuration: widget.viewportDuration,
            amplitudeRange: _amplitudeRange,
          );
          return CustomPaint(
            painter: _EcgPainter(
              layout: layout,
              color: widget.color,
              showScaleLabels: widget.showScaleLabels,
              timeAxis: widget.timeAxis,
              timeUnitLabel: widget.timeUnitLabel,
              amplitudeUnitLabel: widget.amplitudeUnitLabel,
              traceProgress: widget.traceProgress.clamp(0, 1),
            ),
          );
        },
      ),
    );
  }
}

class _EcgPainter extends CustomPainter {
  _EcgPainter({
    required this.layout,
    required this.color,
    required this.showScaleLabels,
    required this.timeAxis,
    required this.timeUnitLabel,
    required this.amplitudeUnitLabel,
    required this.traceProgress,
  });

  final EcgWaveformLayout layout;
  final Color color;
  final bool showScaleLabels;
  final EcgTimeAxis timeAxis;
  final String? timeUnitLabel;
  final String? amplitudeUnitLabel;
  final double traceProgress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _drawGrid(canvas, size);
    final traceEndX = size.width * traceProgress;
    final points = layout.points
        .where((point) => point.x <= traceEndX)
        .toList(growable: false);
    if (points.length < 2) {
      canvas.restore();
      return;
    }

    final path = Path()..moveTo(points.first.x, points.first.y);
    for (final point in points.skip(1)) {
      path.lineTo(point.x, point.y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  void _drawGrid(Canvas canvas, Size size) {
    final minorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = color.withValues(alpha: 0.08);
    final majorPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.16);

    final duration = layout.viewportDurationSeconds;
    if (layout.sampleRateHz != null && duration > 0) {
      const minorSeconds = 0.2;
      final lineCount = (duration / minorSeconds).floor();
      for (var index = 0; index <= lineCount; index++) {
        final elapsed = index * minorSeconds;
        final x = elapsed / duration * size.width;
        final isMajor = index % 5 == 0;
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, size.height),
          isMajor ? majorPaint : minorPaint,
        );
        if (isMajor && showScaleLabels && size.height >= 80) {
          final seconds = switch (timeAxis) {
            EcgTimeAxis.relativeToNow => (duration - elapsed).round(),
            EcgTimeAxis.elapsed => elapsed.round(),
          };
          final numericLabel = switch (timeAxis) {
            EcgTimeAxis.relativeToNow when seconds > 0 => '−$seconds',
            _ => '$seconds',
          };
          final label = timeUnitLabel == null
              ? numericLabel
              : '$numericLabel $timeUnitLabel';
          _drawLabel(canvas, label, Offset(x + 3, size.height - 15));
        }
      }
    } else {
      final step = size.height / 6;
      for (var x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), minorPaint);
      }
    }

    if (layout.hasPhysicalAmplitudeScale) {
      const millivoltStep = 0.5;
      final firstLine =
          (layout.amplitudeRange.min / millivoltStep).ceil() * millivoltStep;
      for (
        var value = firstLine;
        value <= layout.amplitudeRange.max;
        value += millivoltStep
      ) {
        final y = layout.yForValue(value);
        final isMajor = (value / 1).abs().remainder(1) < 1e-9;
        canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          isMajor ? majorPaint : minorPaint,
        );
        if (isMajor && showScaleLabels) {
          final valueLabel = value.toStringAsFixed(1);
          final label = amplitudeUnitLabel == null
              ? valueLabel
              : '$valueLabel $amplitudeUnitLabel';
          _drawLabel(canvas, label, Offset(3, y + 2));
        }
      }
    } else {
      final step = size.height / 6;
      for (var y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), minorPaint);
      }
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withValues(alpha: 0.55),
          fontSize: 9,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final safeX = offset.dx.clamp(0.0, layout.width - painter.width);
    final safeY = offset.dy.clamp(0.0, layout.height - painter.height);
    painter.paint(canvas, Offset(safeX, safeY));
  }

  @override
  bool shouldRepaint(_EcgPainter old) =>
      old.layout != layout ||
      old.color != color ||
      old.showScaleLabels != showScaleLabels ||
      old.timeAxis != timeAxis ||
      old.timeUnitLabel != timeUnitLabel ||
      old.amplitudeUnitLabel != amplitudeUnitLabel ||
      old.traceProgress != traceProgress;
}
