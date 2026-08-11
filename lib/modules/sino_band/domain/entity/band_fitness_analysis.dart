import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_metric_validation.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';

enum BandFitnessMetric {
  sleep('sleep'),
  heartRate('heart_rate'),
  spo2('spo2'),
  bloodPressure('blood_pressure'),
  stress('stress'),
  ecg('ecg'),
  met('met');

  const BandFitnessMetric(this.apiValue);

  final String apiValue;

  static BandFitnessMetric? fromApi(String value) =>
      switch (value.trim().toLowerCase()) {
        'sleep' => BandFitnessMetric.sleep,
        'heart_rate' => BandFitnessMetric.heartRate,
        'spo2' => BandFitnessMetric.spo2,
        'blood_pressure' => BandFitnessMetric.bloodPressure,
        'stress' => BandFitnessMetric.stress,
        'ecg' => BandFitnessMetric.ecg,
        'met' => BandFitnessMetric.met,
        _ => null,
      };

  static BandFitnessMetric? fromBandMetricType(BandMetricType type) =>
      switch (type) {
        BandMetricType.temperature => null,
        BandMetricType.heartRate => BandFitnessMetric.heartRate,
        BandMetricType.spo2 => BandFitnessMetric.spo2,
        BandMetricType.bloodPressure => BandFitnessMetric.bloodPressure,
        BandMetricType.stress => BandFitnessMetric.stress,
      };
}

enum BandFitnessEcgClassification {
  normal('normal'),
  abnormal('abnormal'),
  possibleAfib('possible_afib'),
  inconclusive('inconclusive'),
  unclassified('unclassified'),
  poorSignal('poor_signal'),
  leadOff('lead_off'),
  failed('failed');

  const BandFitnessEcgClassification(this.apiValue);

  final String apiValue;

  static BandFitnessEcgClassification fromApi(String value) =>
      switch (value.trim().toLowerCase()) {
        'normal' => BandFitnessEcgClassification.normal,
        'abnormal' => BandFitnessEcgClassification.abnormal,
        'possible_afib' => BandFitnessEcgClassification.possibleAfib,
        'inconclusive' => BandFitnessEcgClassification.inconclusive,
        'poor_signal' => BandFitnessEcgClassification.poorSignal,
        'lead_off' => BandFitnessEcgClassification.leadOff,
        'failed' => BandFitnessEcgClassification.failed,
        _ => BandFitnessEcgClassification.unclassified,
      };

  static BandFitnessEcgClassification fromVendor(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'normal' => BandFitnessEcgClassification.normal,
      'abnormal' => BandFitnessEcgClassification.abnormal,
      'afib' ||
      'possible_afib' ||
      'possible afib' => BandFitnessEcgClassification.possibleAfib,
      'inconclusive' => BandFitnessEcgClassification.inconclusive,
      'poor_signal' || 'poor signal' => BandFitnessEcgClassification.poorSignal,
      'lead_off' || 'lead off' => BandFitnessEcgClassification.leadOff,
      'failed' => BandFitnessEcgClassification.failed,
      _ => BandFitnessEcgClassification.unclassified,
    };
  }
}

enum BandFitnessMetMode {
  instantaneous('instantaneous'),
  accumulated('accumulated');

  const BandFitnessMetMode(this.apiValue);

  final String apiValue;
}

enum BandFitnessUrgency {
  none,
  repeat,
  contactClinician,
  urgent,
  emergency,
  unknown;

  static BandFitnessUrgency fromApi(String value) =>
      switch (value.trim().toLowerCase()) {
        'none' => BandFitnessUrgency.none,
        'repeat' => BandFitnessUrgency.repeat,
        'contact_clinician' => BandFitnessUrgency.contactClinician,
        'urgent' => BandFitnessUrgency.urgent,
        'emergency' => BandFitnessUrgency.emergency,
        _ => BandFitnessUrgency.unknown,
      };
}

class BandFitnessMeasurement {
  const BandFitnessMeasurement({
    required this.metric,
    required this.measuredAt,
    this.value,
    this.systolic,
    this.diastolic,
    this.heartRate,
    this.ageYears,
    this.resting = false,
    this.totalMinutes,
    this.deepMinutes,
    this.lightMinutes,
    this.remMinutes,
    this.awakeMinutes,
    this.wakeCount,
    this.vendorSleepQuality,
    this.ecgClassification,
    this.averageHeartRate,
    this.durationSeconds,
    this.samplingFrequencyHz,
    this.vendorCode,
    this.metMode,
    this.periodMinutes,
  });

  const BandFitnessMeasurement.sleep({
    required DateTime measuredAt,
    required int totalMinutes,
    int? deepMinutes,
    int? lightMinutes,
    int? remMinutes,
    int? awakeMinutes,
    int? wakeCount,
    int? vendorSleepQuality,
  }) : this(
         metric: BandFitnessMetric.sleep,
         measuredAt: measuredAt,
         totalMinutes: totalMinutes,
         deepMinutes: deepMinutes,
         lightMinutes: lightMinutes,
         remMinutes: remMinutes,
         awakeMinutes: awakeMinutes,
         wakeCount: wakeCount,
         vendorSleepQuality: vendorSleepQuality,
       );

  const BandFitnessMeasurement.ecg({
    required DateTime measuredAt,
    required BandFitnessEcgClassification classification,
    int? averageHeartRate,
    int? durationSeconds,
    int? samplingFrequencyHz,
    String? vendorCode,
  }) : this(
         metric: BandFitnessMetric.ecg,
         measuredAt: measuredAt,
         ecgClassification: classification,
         averageHeartRate: averageHeartRate,
         durationSeconds: durationSeconds,
         samplingFrequencyHz: samplingFrequencyHz,
         vendorCode: vendorCode,
       );

  const BandFitnessMeasurement.met({
    required DateTime measuredAt,
    required num value,
    required BandFitnessMetMode mode,
    int? periodMinutes,
  }) : this(
         metric: BandFitnessMetric.met,
         measuredAt: measuredAt,
         value: value,
         metMode: mode,
         periodMinutes: periodMinutes,
       );

  factory BandFitnessMeasurement.fromBandMetric(
    BandMetric metric, {
    int? ageYears,
    bool resting = false,
  }) {
    final fitnessMetric = BandFitnessMetric.fromBandMetricType(metric.type);
    if (fitnessMetric == null || !BandMetricValidation.isValidMetric(metric)) {
      throw ArgumentError.value(metric, 'metric', 'Unsupported or invalid');
    }
    return BandFitnessMeasurement(
      metric: fitnessMetric,
      measuredAt: metric.timestamp,
      value: metric.value,
      systolic: metric.systolic,
      diastolic: metric.diastolic,
      ageYears: ageYears,
      resting: resting,
    );
  }

  factory BandFitnessMeasurement.fromHistoricalRecord(
    BandRecord record, {
    BandFitnessMetMode? metMode,
  }) {
    if (!BandMetricValidation.isValidRecord(record)) {
      throw ArgumentError.value(record, 'record', 'Invalid historical record');
    }

    return switch (record.type) {
      'heart_rate' => BandFitnessMeasurement(
        metric: BandFitnessMetric.heartRate,
        measuredAt: record.measuredAt,
        value: _requiredValue(record),
      ),
      'spo2' => BandFitnessMeasurement(
        metric: BandFitnessMetric.spo2,
        measuredAt: record.measuredAt,
        value: _requiredValue(record),
      ),
      'blood_pressure' => BandFitnessMeasurement(
        metric: BandFitnessMetric.bloodPressure,
        measuredAt: record.measuredAt,
        systolic: _requiredInt(record.systolic, 'systolic'),
        diastolic: _requiredInt(record.diastolic, 'diastolic'),
      ),
      'stress' => BandFitnessMeasurement(
        metric: BandFitnessMetric.stress,
        measuredAt: record.measuredAt,
        value: _requiredValue(record),
      ),
      'ecg' => _fromHistoricalEcgRecord(record),
      'met' => BandFitnessMeasurement.met(
        measuredAt: record.measuredAt,
        value: _requiredValue(record),
        mode:
            metMode ??
            (throw ArgumentError('Historical MET mode must be known')),
      ),
      'sleep' => _fromHistoricalSleepRecord(record),
      _ => throw ArgumentError.value(
        record.type,
        'record.type',
        'Unsupported historical fitness record',
      ),
    };
  }

  static BandFitnessMeasurement? tryFromHistoricalRecord(
    BandRecord record, {
    BandFitnessMetMode? metMode,
  }) {
    try {
      return BandFitnessMeasurement.fromHistoricalRecord(
        record,
        metMode: metMode,
      );
    } on ArgumentError {
      return null;
    }
  }

  factory BandFitnessMeasurement.fromSleepDayAggregate(
    BandSleepDayAggregate aggregate,
  ) {
    if (aggregate.episodes.isEmpty || aggregate.asleepMin <= 0) {
      throw ArgumentError.value(
        aggregate,
        'aggregate',
        'Sleep aggregate has no completed sleep',
      );
    }
    final measuredAt = aggregate.episodes
        .map((episode) => episode.endedAt)
        .reduce((left, right) => left.isAfter(right) ? left : right);
    return BandFitnessMeasurement.sleep(
      measuredAt: measuredAt,
      totalMinutes: aggregate.asleepMin,
      deepMinutes: aggregate.deepMin,
      lightMinutes: aggregate.lightMin,
      remMinutes: aggregate.remMin,
      awakeMinutes: aggregate.awakeMin,
      vendorSleepQuality: aggregate.score,
    );
  }

  static BandFitnessMeasurement? tryFromSleepDayAggregate(
    BandSleepDayAggregate aggregate,
  ) {
    try {
      return BandFitnessMeasurement.fromSleepDayAggregate(aggregate);
    } on ArgumentError {
      return null;
    }
  }

  static BandFitnessMeasurement _fromHistoricalEcgRecord(BandRecord record) {
    final vendorCode = record.result?.trim();
    final averageHeartRate = record.value?.round();
    final durationSeconds = record.waveformDuration?.inSeconds;
    if (averageHeartRate == null || averageHeartRate <= 0) {
      throw ArgumentError('Historical ECG heart rate is missing');
    }
    if (durationSeconds == null || durationSeconds <= 0) {
      throw ArgumentError('Historical ECG duration is missing');
    }
    return BandFitnessMeasurement.ecg(
      measuredAt: record.measuredAt,
      classification: BandFitnessEcgClassification.fromVendor(vendorCode),
      averageHeartRate: averageHeartRate,
      durationSeconds: durationSeconds,
      samplingFrequencyHz: record.waveformRateHz,
      vendorCode: vendorCode == null || vendorCode.isEmpty ? null : vendorCode,
    );
  }

  static BandFitnessMeasurement _fromHistoricalSleepRecord(BandRecord record) {
    final session = record.sleepSession;
    if (session == null || session.asleepMin <= 0) {
      throw ArgumentError('Historical sleep record is incomplete');
    }
    return BandFitnessMeasurement.sleep(
      measuredAt: session.endedAt,
      totalMinutes: session.asleepMin,
      deepMinutes: session.deepMin,
      lightMinutes: session.lightMin,
      remMinutes: session.remMin,
      awakeMinutes: session.awakeMin,
      vendorSleepQuality: session.score,
    );
  }

  static num _requiredValue(BandRecord record) {
    final value = record.value;
    if (value == null) {
      throw ArgumentError.value(
        record,
        'record',
        'Historical value is missing',
      );
    }
    return value;
  }

  static int _requiredInt(int? value, String field) {
    if (value == null) throw ArgumentError('$field is missing');
    return value;
  }

  /// Stable in-memory identity for duplicate guards and associating an AI
  /// result with the selected history record. It is intentionally not sent as
  /// the backend measurement ID; only the backend may issue that ID.
  String get identityKey => <Object?>[
    metric.apiValue,
    measuredAt.toUtc().toIso8601String(),
    value,
    systolic,
    diastolic,
    heartRate,
    resting,
    totalMinutes,
    deepMinutes,
    lightMinutes,
    remMinutes,
    awakeMinutes,
    wakeCount,
    vendorSleepQuality,
    ecgClassification?.apiValue,
    averageHeartRate,
    durationSeconds,
    samplingFrequencyHz,
    vendorCode,
    metMode?.apiValue,
    periodMinutes,
  ].join('|');

  final BandFitnessMetric metric;
  final DateTime measuredAt;
  final num? value;
  final int? systolic;
  final int? diastolic;
  final int? heartRate;
  final int? ageYears;
  final bool resting;
  final int? totalMinutes;
  final int? deepMinutes;
  final int? lightMinutes;
  final int? remMinutes;
  final int? awakeMinutes;
  final int? wakeCount;
  final int? vendorSleepQuality;
  final BandFitnessEcgClassification? ecgClassification;
  final int? averageHeartRate;
  final int? durationSeconds;
  final int? samplingFrequencyHz;
  final String? vendorCode;
  final BandFitnessMetMode? metMode;
  final int? periodMinutes;

  static BandFitnessMeasurement? tryFromBandMetric(
    BandMetric metric, {
    int? ageYears,
    bool resting = false,
  }) {
    try {
      return BandFitnessMeasurement.fromBandMetric(
        metric,
        ageYears: ageYears,
        resting: resting,
      );
    } on ArgumentError {
      return null;
    }
  }
}

class BandFitnessAnalysis {
  const BandFitnessAnalysis({
    required this.measurementId,
    required this.metric,
    required this.language,
    required this.classification,
    required this.severity,
    required this.urgency,
    required this.title,
    required this.message,
    required this.recommendations,
    required this.requiresRepeat,
    required this.medicalDiagnosis,
    required this.disclaimer,
    required this.ruleVersion,
    required this.variantId,
  });

  final String measurementId;
  final String metric;
  final String language;
  final String classification;
  final String severity;
  final BandFitnessUrgency urgency;
  final String title;
  final String message;
  final List<String> recommendations;
  final bool requiresRepeat;
  final bool medicalDiagnosis;
  final String disclaimer;
  final String ruleVersion;
  final int variantId;
}
