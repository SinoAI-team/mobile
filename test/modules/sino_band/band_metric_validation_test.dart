import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_metric_validation.dart';

void main() {
  test('rejects SDK placeholder vitals and accepts plausible readings', () {
    final now = DateTime(2026, 7, 11);

    expect(
      BandMetricValidation.isValidMetric(
        BandMetric(type: BandMetricType.heartRate, timestamp: now, value: 1),
      ),
      isFalse,
    );
    expect(
      BandMetricValidation.isValidMetric(
        BandMetric(type: BandMetricType.heartRate, timestamp: now, value: 72),
      ),
      isTrue,
    );
    expect(
      BandMetricValidation.isValidMetric(
        BandMetric(
          type: BandMetricType.bloodPressure,
          timestamp: now,
          systolic: 117,
          diastolic: 84,
        ),
      ),
      isTrue,
    );
    expect(
      BandMetricValidation.isValidMetric(
        BandMetric(
          type: BandMetricType.bloodPressure,
          timestamp: now,
          systolic: 0,
          diastolic: 0,
        ),
      ),
      isFalse,
    );
  });
}
