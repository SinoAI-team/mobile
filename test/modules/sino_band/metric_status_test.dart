import 'package:flutter/material.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_status.dart';

void main() {
  test('heart-rate level shows a normal marker in the healthy segment', () {
    final level = metricLevelFor(BandMetricType.heartRate, value: 70);

    expect(level, isNotNull);
    expect(level!.status.color, bandHealthy);
    expect(level.marker, closeTo(0.3, 0.001));
    expect(level.segmentColors, hasLength(5));
  });

  test(
    'blood-pressure level uses systolic value and both pressure readings',
    () {
      final level = metricLevelFor(
        BandMetricType.bloodPressure,
        systolic: 135,
        diastolic: 85,
      );

      expect(level, isNotNull);
      expect(level!.status.color, bandWarning);
      expect(level.marker, closeTo(0.55, 0.001));
    },
  );

  test('low SpO2 is positioned in the warning portion of its scale', () {
    final level = metricLevelFor(BandMetricType.spo2, value: 88);

    expect(level, isNotNull);
    expect(level!.status.color, bandCritical);
    expect(level.marker, closeTo(0.4, 0.001));
    expect(level.segmentColors, <Color>[
      bandCritical,
      bandWarning,
      bandHealthy,
    ]);
  });
}
