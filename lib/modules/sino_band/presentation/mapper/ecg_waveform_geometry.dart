import 'dart:math' as math;

import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';

/// Data-space amplitude limits retained for the lifetime of one ECG session.
///
/// The limits only expand as samples arrive. This prevents a rolling window
/// from changing the vertical scale on every batch and visually reshaping the
/// same heartbeat. Padding is applied later in screen space, so repeatedly
/// resolving this range does not slowly inflate it.
class EcgAmplitudeRange {
  const EcgAmplitudeRange({required this.min, required this.max});

  final double min;
  final double max;

  double get span => max - min;

  bool get isValid => min.isFinite && max.isFinite && max >= min;
}

class EcgWaveformPoint {
  const EcgWaveformPoint({
    required this.sampleIndex,
    required this.value,
    required this.x,
    required this.y,
  });

  final int sampleIndex;
  final double value;
  final double x;
  final double y;
}

class EcgWaveformLayout {
  const EcgWaveformLayout({
    required this.points,
    required this.amplitudeRange,
    required this.viewportSampleCount,
    required this.visibleSampleCount,
    required this.viewportDurationSeconds,
    required this.sampleRateHz,
    required this.signalUnit,
    required this.width,
    required this.height,
    required this.verticalPadding,
  });

  final List<EcgWaveformPoint> points;
  final EcgAmplitudeRange amplitudeRange;
  final int viewportSampleCount;
  final int visibleSampleCount;
  final double viewportDurationSeconds;
  final int? sampleRateHz;
  final EcgSignalUnit signalUnit;
  final double width;
  final double height;
  final double verticalPadding;

  bool get hasPhysicalAmplitudeScale => signalUnit == EcgSignalUnit.millivolt;

  double yForValue(double value) {
    final usableHeight = math.max(0, height - (verticalPadding * 2));
    final span = _safeSpan(amplitudeRange);
    return height -
        verticalPadding -
        ((value - amplitudeRange.min) / span * usableHeight);
  }
}

/// Pure ECG-to-screen mapper shared by the live chart and history viewer.
///
/// It deliberately does not filter or smooth samples. When there are more
/// samples than horizontal pixels, every pixel bucket retains its local min and
/// max in original time order, preserving narrow QRS peaks.
abstract final class EcgWaveformGeometry {
  static const Duration defaultViewportDuration = Duration(seconds: 6);
  static const double _defaultMillivoltLimit = 2;
  static const double _verticalPaddingFraction = 0.12;

  static EcgAmplitudeRange resolveAmplitudeRange({
    required List<double> samples,
    required EcgSignalUnit signalUnit,
    EcgAmplitudeRange? previous,
  }) {
    var minValue = previous?.min ?? double.infinity;
    var maxValue = previous?.max ?? double.negativeInfinity;

    if (signalUnit == EcgSignalUnit.millivolt) {
      minValue = math.min(minValue, -_defaultMillivoltLimit);
      maxValue = math.max(maxValue, _defaultMillivoltLimit);
    }

    for (final sample in samples) {
      if (!sample.isFinite) continue;
      minValue = math.min(minValue, sample);
      maxValue = math.max(maxValue, sample);
    }

    if (!minValue.isFinite || !maxValue.isFinite) {
      return const EcgAmplitudeRange(min: -1, max: 1);
    }
    if ((maxValue - minValue).abs() < 1e-9) {
      final halfSpan = math.max(1, maxValue.abs() * 0.1);
      return EcgAmplitudeRange(
        min: minValue - halfSpan,
        max: maxValue + halfSpan,
      );
    }
    return EcgAmplitudeRange(min: minValue, max: maxValue);
  }

  static EcgWaveformLayout layout({
    required List<double> samples,
    required double width,
    required double height,
    required EcgSignalUnit signalUnit,
    int? sampleRateHz,
    Duration viewportDuration = defaultViewportDuration,
    EcgAmplitudeRange? amplitudeRange,
  }) {
    final safeWidth = math.max(0, width).toDouble();
    final safeHeight = math.max(0, height).toDouble();
    final validRate = sampleRateHz != null && sampleRateHz > 0
        ? sampleRateHz
        : null;
    final durationSeconds = math.max(
      viewportDuration.inMicroseconds / Duration.microsecondsPerSecond,
      1 / Duration.microsecondsPerSecond,
    );
    final timedCapacity = validRate == null
        ? null
        : math.max(2, (validRate * durationSeconds).round());
    final viewportSampleCount = timedCapacity ?? math.max(2, samples.length);
    final sourceStart = math.max(0, samples.length - viewportSampleCount);
    final visible = <_IndexedSample>[];
    for (var index = sourceStart; index < samples.length; index++) {
      final value = samples[index];
      if (value.isFinite) {
        visible.add(_IndexedSample(index: index, value: value));
      }
    }
    final range = amplitudeRange?.isValid == true
        ? amplitudeRange!
        : resolveAmplitudeRange(
            samples: visible.map((e) => e.value).toList(),
            signalUnit: signalUnit,
          );
    final verticalPadding = safeHeight * _verticalPaddingFraction;
    final keptSamples = _peakSafeDecimate(visible, safeWidth);
    final visibleSlotCount = math.min(samples.length, viewportSampleCount);
    final firstVisibleIndex = math.max(0, samples.length - visibleSlotCount);
    final leadingEmptySlots = viewportSampleCount - visibleSlotCount;
    final span = _safeSpan(range);
    final usableHeight = math.max(0, safeHeight - (verticalPadding * 2));

    final points = keptSamples
        .map((sample) {
          final localIndex = sample.index - firstVisibleIndex;
          final slot = leadingEmptySlots + localIndex;
          final x = viewportSampleCount <= 1
              ? 0.0
              : slot / (viewportSampleCount - 1) * safeWidth;
          final y =
              safeHeight -
              verticalPadding -
              ((sample.value - range.min) / span * usableHeight);
          return EcgWaveformPoint(
            sampleIndex: sample.index,
            value: sample.value,
            x: x,
            y: y,
          );
        })
        .toList(growable: false);

    return EcgWaveformLayout(
      points: points,
      amplitudeRange: range,
      viewportSampleCount: viewportSampleCount,
      visibleSampleCount: visible.length,
      viewportDurationSeconds: validRate == null
          ? 0
          : viewportSampleCount / validRate,
      sampleRateHz: validRate,
      signalUnit: signalUnit,
      width: safeWidth,
      height: safeHeight,
      verticalPadding: verticalPadding,
    );
  }

  static List<_IndexedSample> _peakSafeDecimate(
    List<_IndexedSample> samples,
    double width,
  ) {
    if (samples.length < 3 || width <= 0) return samples;
    final bucketCount = math.max(1, width.floor());
    if (samples.length <= bucketCount * 2) return samples;

    final result = <_IndexedSample>[];
    for (var bucket = 0; bucket < bucketCount; bucket++) {
      final start = bucket * samples.length ~/ bucketCount;
      final end = math.max(
        start + 1,
        (bucket + 1) * samples.length ~/ bucketCount,
      );
      var minSample = samples[start];
      var maxSample = samples[start];
      for (var index = start + 1; index < end; index++) {
        final sample = samples[index];
        if (sample.value < minSample.value) minSample = sample;
        if (sample.value > maxSample.value) maxSample = sample;
      }
      if (minSample.index <= maxSample.index) {
        result.add(minSample);
        if (maxSample.index != minSample.index) result.add(maxSample);
      } else {
        result.add(maxSample);
        result.add(minSample);
      }
    }
    return result;
  }
}

class _IndexedSample {
  const _IndexedSample({required this.index, required this.value});

  final int index;
  final double value;
}

double _safeSpan(EcgAmplitudeRange range) {
  final span = range.span;
  return span.isFinite && span.abs() >= 1e-9 ? span : 1;
}
