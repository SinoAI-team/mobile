import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';

/// Rejects vendor-SDK placeholders (commonly 0 or 1) and physically implausible
/// readings before they reach charts, statistics, local history, or the API.
abstract final class BandMetricValidation {
  static bool isValidMetric(BandMetric metric) => switch (metric.type) {
    BandMetricType.heartRate => _between(metric.value, 30, 240),
    BandMetricType.spo2 => _between(metric.value, 50, 100),
    BandMetricType.temperature => _between(metric.value, 30, 45),
    BandMetricType.stress => _between(metric.value, 1, 100),
    BandMetricType.bloodPressure =>
      _between(metric.systolic, 60, 250) &&
          _between(metric.diastolic, 30, 150) &&
          metric.systolic! > metric.diastolic!,
  };

  static bool isValidRecord(BandRecord record) => switch (record.type) {
    'heart_rate' => _between(record.value, 30, 240),
    'spo2' => _between(record.value, 50, 100),
    'temperature' => _between(record.value, 30, 45),
    'stress' => _between(record.value, 1, 100),
    'blood_pressure' =>
      _between(record.systolic, 60, 250) &&
          _between(record.diastolic, 30, 150) &&
          record.systolic! > record.diastolic!,
    _ => true,
  };

  static bool _between(num? value, num minimum, num maximum) =>
      value != null && value >= minimum && value <= maximum;
}
