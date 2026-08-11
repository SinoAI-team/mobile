import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/data/model/band_record_model.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';

/// The upload payload + local store both round-trip [BandRecordModel] through JSON —
/// a serialization bug would silently corrupt or drop collected health data.
void main() {
  group('BandRecord toJson/fromJson round-trip', () {
    test('scalar vital (heart_rate)', () {
      final r = BandRecord(
        type: 'heart_rate',
        measuredAt: DateTime.utc(2026, 7, 1, 12, 30),
        source: BandRecordSource.live,
        value: 72,
      );
      final model = BandRecordModel.fromEntity(r);
      final back = BandRecordModel.fromJson(model.toJson()).toEntity();
      expect(back.type, 'heart_rate');
      expect(back.value, 72);
      expect(back.primaryValue, 72.0);
      expect(back.source, BandRecordSource.live);
      expect(back.measuredAt.toUtc(), r.measuredAt);
    });

    test('blood pressure keeps systolic/diastolic, not a scalar value', () {
      final r = BandRecord(
        type: 'blood_pressure',
        measuredAt: DateTime.utc(2026, 7, 1, 12),
        source: BandRecordSource.origin,
        systolic: 120,
        diastolic: 80,
      );
      final json = BandRecordModel.fromEntity(r).toJson();
      expect(json['value'], {'systolic': 120, 'diastolic': 80});
      expect(json.containsKey('steps'), isFalse);
      final back = BandRecordModel.fromJson(json).toEntity();
      expect(back.systolic, 120);
      expect(back.diastolic, 80);
      expect(back.value, isNull);
      expect(back.primaryValue, 120.0); // systolic drives the chart
    });

    test('steps round-trip', () {
      final r = BandRecord(
        type: 'steps',
        measuredAt: DateTime.utc(2026, 7, 1, 14),
        source: BandRecordSource.origin,
        steps: 240,
      );
      final json = BandRecordModel.fromEntity(r).toJson();
      expect(json['steps'], 240);
      final back = BandRecordModel.fromJson(json).toEntity();
      expect(back.steps, 240);
      expect(back.primaryValue, 240.0);
    });

    test('measured_at is serialized as UTC ISO-8601', () {
      final r = BandRecord(
        type: 'spo2',
        measuredAt: DateTime.utc(2026, 7, 1, 9, 5),
        source: BandRecordSource.live,
        value: 98,
      );
      expect(
        BandRecordModel.fromEntity(r).toJson()['measured_at'],
        '2026-07-01T09:05:00.000Z',
      );
    });
  });

  test('history payload maps every local history metric', () {
    final at = DateTime.utc(2026, 7, 1, 23);
    final records = BandRecord.fromHistory(
      HistorySyncEvent(
        kind: HistorySyncKind.record,
        bucketAt: at,
        hr: 72,
        spo2: 98,
        systolic: 120,
        diastolic: 80,
        steps: 240,
        temperature: 36.6,
        stress: 34,
        hrv: 48,
        met: 2.4,
        sleepDeepMin: 140,
        sleepLightMin: 260,
        sleepAwakeMin: 20,
        sleepScore: 85,
      ),
    );

    expect(records.map((record) => record.type), [
      'heart_rate',
      'spo2',
      'steps',
      'blood_pressure',
      'temperature',
      'stress',
      'hrv',
      'met',
      'sleep_deep',
      'sleep_light',
      'sleep_awake',
      'sleep_score',
      'sleep',
    ]);
    final sleep = records.firstWhere((record) => record.type == 'sleep');
    expect(sleep.measuredAt, DateTime.utc(2026, 7, 2, 6));
    expect(sleep.sleepDeepMin, 140);
    expect(sleep.sleepLightMin, 260);
    expect(sleep.sleepAwakeMin, 20);
    final hrv = records.firstWhere((record) => record.type == 'hrv');
    expect(hrv.value, 48);
    expect(hrv.hrv, 48);
    expect(
      records
          .where((record) => record.type != 'sleep')
          .every((record) => record.measuredAt == at),
      isTrue,
    );
    expect(
      records.every((record) => record.source == BandRecordSource.origin),
      isTrue,
    );
  });
}
