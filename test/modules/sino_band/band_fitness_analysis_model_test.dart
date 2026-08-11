import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/data/model/band_fitness_analysis_models.dart';
import 'package:sinoai/modules/sino_band/data/model/band_fitness_analysis_mapper.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';

void main() {
  group('Band fitness analysis request', () {
    test('maps a completed blood pressure reading to API contract', () {
      final measuredAt = DateTime.parse('2026-07-13T10:30:00+05:00');
      final measurement = BandFitnessMeasurement.fromBandMetric(
        BandMetric(
          type: BandMetricType.bloodPressure,
          timestamp: measuredAt,
          systolic: 128,
          diastolic: 82,
        ),
      );

      final request = BandFitnessAnalysisMapper.fromMeasurement(
        measurement: measurement,
        userId: '8fa43de5-f495-4dd9-bd89-ea74750545a7',
        language: 'uz_latin',
      );

      final json = request.toJson();
      expect(json['schema_version'], '1.0');
      expect(json['user_id'], '8fa43de5-f495-4dd9-bd89-ea74750545a7');
      expect(request.metric, BandFitnessMetric.bloodPressure);
      expect(json.containsKey('metric'), isFalse);
      expect(json['measured_at'], '2026-07-13T05:30:00.000Z');
      expect(json['source'], 'sino_band');
      expect(json['language'], 'uz_latin');
      expect(json['units'], {'systolic': 'mmHg', 'diastolic': 'mmHg'});
      expect(json['quality'], {
        'measurement_status': 'completed',
        'sdk_valid': true,
        'wear_valid': true,
      });
      expect(json['context'], {
        'resting': false,
        'concerning_symptoms': false,
        'symptoms': <String>[],
      });
      expect(json['values'], {
        'systolic': 128,
        'diastolic': 82,
        'measurement_mode': 'unknown',
      });
    });

    test('supports HR, SpO2 and stress but rejects temperature', () {
      final at = DateTime.utc(2026, 7, 13, 5, 30);

      expect(
        BandFitnessMeasurement.fromBandMetric(
          BandMetric(type: BandMetricType.heartRate, timestamp: at, value: 74),
        ).metric,
        BandFitnessMetric.heartRate,
      );
      expect(
        BandFitnessMeasurement.fromBandMetric(
          BandMetric(type: BandMetricType.spo2, timestamp: at, value: 97),
        ).metric,
        BandFitnessMetric.spo2,
      );
      expect(
        BandFitnessMeasurement.fromBandMetric(
          BandMetric(type: BandMetricType.stress, timestamp: at, value: 68),
        ).metric,
        BandFitnessMetric.stress,
      );
      expect(
        BandFitnessMeasurement.tryFromBandMetric(
          BandMetric(
            type: BandMetricType.temperature,
            timestamp: at,
            value: 36.6,
          ),
        ),
        isNull,
      );
    });
  });

  test('response maps machine fields and keeps localized content', () {
    final entity = BandFitnessAnalysisResponseModel.fromJson({
      'measurement_id': '3a5a2dd4-7dbf-44ca-a880-da770a153cf5',
      'metric': 'blood_pressure',
      'language': 'en',
      'classification': 'bp_stage_1',
      'severity': 'medium',
      'urgency': 'contact_clinician',
      'title': 'Blood pressure is elevated',
      'message': 'Confirm the result on other days.',
      'recommendations': <String>['Measure again after resting'],
      'requires_repeat': true,
      'medical_diagnosis': false,
      'disclaimer': 'This is not a medical diagnosis.',
      'rule_version': 'fitness-rules-2026-07-v1',
      'variant_id': 1,
    }).toEntity();

    expect(entity.urgency, BandFitnessUrgency.contactClinician);
    expect(entity.requiresRepeat, isTrue);
    expect(entity.medicalDiagnosis, isFalse);
    expect(entity.title, 'Blood pressure is elevated');
    expect(entity.recommendations, ['Measure again after resting']);
  });

  test('serializes every dedicated metric with only its allowed values', () {
    final measuredAt = DateTime.utc(2026, 7, 13, 5, 30);
    const userId = '8fa43de5-f495-4dd9-bd89-ea74750545a7';

    void expectPayload(
      BandFitnessMeasurement measurement, {
      required Map<String, String> units,
      required Map<String, dynamic> values,
      bool resting = false,
    }) {
      final request = BandFitnessAnalysisMapper.fromMeasurement(
        measurement: measurement,
        userId: userId,
        language: 'uz_latin',
      );
      expect(request.toJson(), {
        'schema_version': '1.0',
        'user_id': userId,
        'measured_at': '2026-07-13T05:30:00.000Z',
        'source': 'sino_band',
        'language': 'uz_latin',
        'units': units,
        'quality': {
          'measurement_status': 'completed',
          'sdk_valid': true,
          'wear_valid': true,
        },
        'context': {
          'resting': resting,
          'concerning_symptoms': false,
          'symptoms': <String>[],
        },
        'values': values,
      });
      expect(request.toJson().containsKey('metric'), isFalse);
    }

    expectPayload(
      BandFitnessMeasurement.sleep(
        measuredAt: measuredAt,
        totalMinutes: 480,
        deepMinutes: 120,
        lightMinutes: 240,
        remMinutes: 90,
        awakeMinutes: 30,
        vendorSleepQuality: 85,
      ),
      units: const {
        'total_minutes': 'minutes',
        'deep_minutes': 'minutes',
        'light_minutes': 'minutes',
        'rem_minutes': 'minutes',
        'awake_minutes': 'minutes',
        'wake_count': 'count',
      },
      values: const {
        'total_minutes': 480,
        'deep_minutes': 120,
        'light_minutes': 240,
        'rem_minutes': 90,
        'awake_minutes': 30,
        'vendor_sleep_quality': 85,
      },
    );
    expectPayload(
      BandFitnessMeasurement(
        metric: BandFitnessMetric.heartRate,
        measuredAt: measuredAt,
        value: 74,
        resting: true,
      ),
      units: const {'bpm': 'bpm'},
      values: const {'bpm': 74},
      resting: true,
    );
    expectPayload(
      BandFitnessMeasurement(
        metric: BandFitnessMetric.bloodPressure,
        measuredAt: measuredAt,
        systolic: 128,
        diastolic: 82,
        heartRate: 72,
      ),
      units: const {'systolic': 'mmHg', 'diastolic': 'mmHg'},
      values: const {
        'systolic': 128,
        'diastolic': 82,
        'heart_rate': 72,
        'measurement_mode': 'unknown',
      },
    );
    expectPayload(
      BandFitnessMeasurement(
        metric: BandFitnessMetric.stress,
        measuredAt: measuredAt,
        value: 68,
      ),
      units: const {'score': 'score'},
      values: const {'score': 68},
    );
    expectPayload(
      BandFitnessMeasurement(
        metric: BandFitnessMetric.spo2,
        measuredAt: measuredAt,
        value: 97,
        heartRate: 72,
      ),
      units: const {'percent': 'percent'},
      values: const {'percent': 97, 'heart_rate': 72},
    );
    expectPayload(
      BandFitnessMeasurement.ecg(
        measuredAt: measuredAt,
        classification: BandFitnessEcgClassification.possibleAfib,
        averageHeartRate: 88,
        durationSeconds: 30,
        samplingFrequencyHz: 128,
        vendorCode: 'AFIB',
      ),
      units: const {
        'average_heart_rate': 'bpm',
        'duration_seconds': 'seconds',
        'sampling_frequency_hz': 'Hz',
      },
      values: const {
        'classification': 'possible_afib',
        'average_heart_rate': 88,
        'duration_seconds': 30,
        'sampling_frequency_hz': 128,
        'vendor_code': 'AFIB',
      },
    );
    expectPayload(
      BandFitnessMeasurement.met(
        measuredAt: measuredAt,
        value: 5.5,
        mode: BandFitnessMetMode.accumulated,
        periodMinutes: 30,
      ),
      units: const {'value': 'MET', 'period_minutes': 'minutes'},
      values: const {'value': 5.5, 'mode': 'accumulated', 'period_minutes': 30},
    );
  });

  test('historical measurements use the exact dedicated API payloads', () {
    const userId = '8fa43de5-f495-4dd9-bd89-ea74750545a7';
    const language = 'uz_latin';
    final measuredAt = DateTime(2026, 7, 13, 10, 30);

    void expectHistoricalPayload(
      BandFitnessMeasurement measurement, {
      required Map<String, String> units,
      required Map<String, dynamic> values,
    }) {
      final request = BandFitnessAnalysisMapper.fromMeasurement(
        measurement: measurement,
        userId: userId,
        language: language,
      );
      expect(request.toJson(), {
        'schema_version': '1.0',
        'user_id': userId,
        'measured_at': measurement.measuredAt.toUtc().toIso8601String(),
        'source': 'sino_band',
        'language': language,
        'units': units,
        'quality': {
          'measurement_status': 'completed',
          'sdk_valid': true,
          'wear_valid': true,
        },
        'context': {
          'resting': false,
          'concerning_symptoms': false,
          'symptoms': <String>[],
        },
        'values': values,
      });
      expect(request.toJson().containsKey('metric'), isFalse);
    }

    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'heart_rate',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 74,
        ),
      ),
      units: const {'bpm': 'bpm'},
      values: const {'bpm': 74},
    );
    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'spo2',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 97,
        ),
      ),
      units: const {'percent': 'percent'},
      values: const {'percent': 97},
    );
    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'blood_pressure',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          systolic: 128,
          diastolic: 82,
        ),
      ),
      units: const {'systolic': 'mmHg', 'diastolic': 'mmHg'},
      values: const {
        'systolic': 128,
        'diastolic': 82,
        'measurement_mode': 'unknown',
      },
    );
    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'stress',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 68,
        ),
      ),
      units: const {'score': 'score'},
      values: const {'score': 68},
    );
    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'ecg',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 84,
          result: 'AFIB',
          waveformDurationMs: 30000,
          waveformSampleRateHz: 128,
        ),
      ),
      units: const {
        'average_heart_rate': 'bpm',
        'duration_seconds': 'seconds',
        'sampling_frequency_hz': 'Hz',
      },
      values: const {
        'classification': 'possible_afib',
        'average_heart_rate': 84,
        'duration_seconds': 30,
        'sampling_frequency_hz': 128,
        'vendor_code': 'AFIB',
      },
    );
    expectHistoricalPayload(
      BandFitnessMeasurement.fromHistoricalRecord(
        BandRecord(
          type: 'met',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 5.5,
        ),
        metMode: BandFitnessMetMode.instantaneous,
      ),
      units: const {'value': 'MET', 'period_minutes': 'minutes'},
      values: const {'value': 5.5, 'mode': 'instantaneous'},
    );

    final sleepAggregate = BandSleepPolicy.aggregateDay([
      BandSleepSession(
        startedAt: DateTime(2026, 7, 12, 23),
        endedAt: DateTime(2026, 7, 13, 7),
        deepMin: 120,
        lightMin: 240,
        remMin: 60,
        awakeMin: 60,
        score: 85,
      ),
    ], DateTime(2026, 7, 13));
    expectHistoricalPayload(
      BandFitnessMeasurement.fromSleepDayAggregate(sleepAggregate),
      units: const {
        'total_minutes': 'minutes',
        'deep_minutes': 'minutes',
        'light_minutes': 'minutes',
        'rem_minutes': 'minutes',
        'awake_minutes': 'minutes',
        'wake_count': 'count',
      },
      values: const {
        'total_minutes': 420,
        'deep_minutes': 120,
        'light_minutes': 240,
        'rem_minutes': 60,
        'awake_minutes': 60,
        'vendor_sleep_quality': 85,
      },
    );
  });

  test('rejects invalid stress and unknown MET semantics before transport', () {
    final at = DateTime.utc(2026, 7, 13, 5, 30);
    expect(
      () => BandFitnessAnalysisMapper.fromMeasurement(
        measurement: BandFitnessMeasurement(
          metric: BandFitnessMetric.stress,
          measuredAt: at,
          value: 101,
        ),
        userId: 'user-1',
        language: 'en',
      ),
      throwsArgumentError,
    );
    expect(
      () => BandFitnessAnalysisMapper.fromMeasurement(
        measurement: BandFitnessMeasurement(
          metric: BandFitnessMetric.met,
          measuredAt: at,
          value: 4,
        ),
        userId: 'user-1',
        language: 'en',
      ),
      throwsArgumentError,
    );
  });

  test('maps blank ECG vendor results to unclassified', () {
    final request = BandFitnessAnalysisMapper.fromMeasurement(
      measurement: BandFitnessMeasurement.ecg(
        measuredAt: DateTime.utc(2026, 7, 13, 5, 30),
        classification: BandFitnessAnalysisMapper.ecgClassificationFromVendor(
          '',
        ),
        averageHeartRate: 74,
      ),
      userId: 'user-1',
      language: 'en',
    );

    expect(
      (request as ECGAnalyzeRequestModel).values.toJson()['classification'],
      'unclassified',
    );
  });

  group('Historical fitness measurement mapping', () {
    final measuredAt = DateTime(2026, 7, 13, 10, 30);

    test('maps supported vital records and rejects invalid records', () {
      final heartRate = BandFitnessMeasurement.tryFromHistoricalRecord(
        BandRecord(
          type: 'heart_rate',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 74,
        ),
      );
      final bloodPressure = BandFitnessMeasurement.tryFromHistoricalRecord(
        BandRecord(
          type: 'blood_pressure',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          systolic: 128,
          diastolic: 82,
        ),
      );

      expect(heartRate?.metric, BandFitnessMetric.heartRate);
      expect(heartRate?.value, 74);
      expect(bloodPressure?.metric, BandFitnessMetric.bloodPressure);
      expect(bloodPressure?.systolic, 128);
      expect(bloodPressure?.diastolic, 82);
      expect(
        BandFitnessMeasurement.tryFromHistoricalRecord(
          BandRecord(
            type: 'stress',
            measuredAt: measuredAt,
            source: BandRecordSource.origin,
            value: 101,
          ),
        ),
        isNull,
      );
      expect(
        BandFitnessMeasurement.tryFromHistoricalRecord(
          BandRecord(
            type: 'temperature',
            measuredAt: measuredAt,
            source: BandRecordSource.origin,
            value: 36.6,
          ),
        ),
        isNull,
      );
    });

    test('maps ECG history and falls back to unclassified vendor data', () {
      final measurement = BandFitnessMeasurement.tryFromHistoricalRecord(
        BandRecord(
          type: 'ecg',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: 84,
          result: 'AFIB',
          waveformDurationMs: 30000,
          waveformSampleRateHz: 128,
        ),
      );

      expect(measurement?.metric, BandFitnessMetric.ecg);
      expect(
        measurement?.ecgClassification,
        BandFitnessEcgClassification.possibleAfib,
      );
      expect(measurement?.averageHeartRate, 84);
      expect(measurement?.durationSeconds, 30);
      expect(measurement?.samplingFrequencyHz, 128);
      expect(
        BandFitnessMeasurement.tryFromHistoricalRecord(
          BandRecord(
            type: 'ecg',
            measuredAt: measuredAt,
            source: BandRecordSource.origin,
            value: 84,
            waveformDurationMs: 30000,
          ),
        ),
        isNotNull,
      );
      expect(
        BandFitnessMeasurement.tryFromHistoricalRecord(
          BandRecord(
            type: 'ecg',
            measuredAt: measuredAt,
            source: BandRecordSource.origin,
            value: 84,
            result: 'AFIB',
          ),
        ),
        isNull,
      );
    });

    test('maps a selected sleep day as one aggregate measurement', () {
      final aggregate = BandSleepPolicy.aggregateDay([
        BandSleepSession(
          startedAt: DateTime(2026, 7, 12, 23),
          endedAt: DateTime(2026, 7, 13, 7),
          deepMin: 120,
          lightMin: 240,
          remMin: 60,
          awakeMin: 60,
          score: 85,
        ),
      ], DateTime(2026, 7, 13));

      final measurement = BandFitnessMeasurement.tryFromSleepDayAggregate(
        aggregate,
      );

      expect(measurement?.metric, BandFitnessMetric.sleep);
      expect(measurement?.measuredAt, DateTime(2026, 7, 13, 7));
      expect(measurement?.totalMinutes, 420);
      expect(measurement?.awakeMinutes, 60);
      expect(measurement?.vendorSleepQuality, 85);
    });

    test('requires an explicit MET mode for history', () {
      final record = BandRecord(
        type: 'met',
        measuredAt: measuredAt,
        source: BandRecordSource.origin,
        value: 5.5,
      );

      expect(BandFitnessMeasurement.tryFromHistoricalRecord(record), isNull);
      expect(
        BandFitnessMeasurement.tryFromHistoricalRecord(
          record,
          metMode: BandFitnessMetMode.instantaneous,
        )?.metMode,
        BandFitnessMetMode.instantaneous,
      );
    });
  });
}
