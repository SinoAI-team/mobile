import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_segment.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';

enum BandRecordSource { live, origin }

class BandRecord {
  const BandRecord({
    required this.type,
    required this.measuredAt,
    required this.source,
    this.deviceId,
    this.value,
    this.systolic,
    this.diastolic,
    this.steps,
    this.sleepDeepMin,
    this.sleepLightMin,
    this.sleepAwakeMin,
    this.sleepStartedAt,
    this.sleepRemMin,
    this.sleepScore,
    this.sleepSegments = const <BandSleepSegment>[],
    this.hrv,
    this.result,
    this.samples,
    this.sampleGains,
    this.waveformSampleRateHz,
    this.waveformDisplayRateHz,
    this.waveformEcgType,
    this.waveformTestType,
    this.waveformGain,
    this.waveformSignalSource,
    this.waveformSignalUnit,
    this.waveformDurationMs,
    this.waveformFormatVersion,
    this.isWaveformTruncated = false,
  });

  final String type;
  final DateTime measuredAt;
  final BandRecordSource source;
  final String? deviceId;
  final num? value;
  final int? systolic;
  final int? diastolic;
  final int? steps;
  final int? sleepDeepMin;
  final int? sleepLightMin;
  final int? sleepAwakeMin;
  final DateTime? sleepStartedAt;
  final int? sleepRemMin;
  final int? sleepScore;
  final List<BandSleepSegment> sleepSegments;
  final int? hrv;
  final String? result;

  /// Raw waveform points for records that carry one (currently ECG). Retained
  /// locally only so the daily history can redraw the trace on tap; never part
  /// of the backend upload contract.
  final List<double>? samples;
  final List<double>? sampleGains;
  final int? waveformSampleRateHz;
  final int? waveformDisplayRateHz;
  final int? waveformEcgType;
  final int? waveformTestType;
  final int? waveformGain;
  final EcgSignalSource? waveformSignalSource;
  final EcgSignalUnit? waveformSignalUnit;
  final int? waveformDurationMs;
  final int? waveformFormatVersion;
  final bool isWaveformTruncated;

  int? get waveformRateHz =>
      switch ((waveformDisplayRateHz, waveformSampleRateHz)) {
        (final int display, _) when display > 0 => display,
        (_, final int sample) when sample > 0 => sample,
        _ => null,
      };

  Duration? get waveformDuration {
    final persistedDuration = waveformDurationMs;
    if (persistedDuration != null && persistedDuration > 0) {
      return Duration(milliseconds: persistedDuration);
    }
    final rate = waveformRateHz;
    final sampleCount = samples?.length ?? 0;
    if (rate == null || sampleCount == 0) return null;
    return Duration(
      microseconds: (sampleCount * Duration.microsecondsPerSecond) ~/ rate,
    );
  }

  BandRecord withSteps(int cumulativeSteps) => BandRecord(
    type: type,
    measuredAt: measuredAt,
    source: source,
    deviceId: deviceId,
    value: value,
    systolic: systolic,
    diastolic: diastolic,
    steps: cumulativeSteps,
    sleepDeepMin: sleepDeepMin,
    sleepLightMin: sleepLightMin,
    sleepAwakeMin: sleepAwakeMin,
    sleepStartedAt: sleepStartedAt,
    sleepRemMin: sleepRemMin,
    sleepScore: sleepScore,
    sleepSegments: sleepSegments,
    hrv: hrv,
    result: result,
    samples: samples,
    sampleGains: sampleGains,
    waveformSampleRateHz: waveformSampleRateHz,
    waveformDisplayRateHz: waveformDisplayRateHz,
    waveformEcgType: waveformEcgType,
    waveformTestType: waveformTestType,
    waveformGain: waveformGain,
    waveformSignalSource: waveformSignalSource,
    waveformSignalUnit: waveformSignalUnit,
    waveformDurationMs: waveformDurationMs,
    waveformFormatVersion: waveformFormatVersion,
    isWaveformTruncated: isWaveformTruncated,
  );

  static const Set<String> rawUploadTypes = <String>{
    'heart_rate',
    'spo2',
    'blood_pressure',
    'temperature',
    'stress',
    'steps',
    'sleep',
  };

  static bool isRawUploadType(String type) => rawUploadTypes.contains(type);

  BandSleepSession? get sleepSession {
    if (type != 'sleep') return null;
    final trackedMin =
        (sleepDeepMin ?? 0) +
        (sleepLightMin ?? 0) +
        (sleepAwakeMin ?? 0) +
        (sleepRemMin ?? 0);
    final startedAt =
        sleepStartedAt ?? measuredAt.subtract(Duration(minutes: trackedMin));
    if (trackedMin <= 0 || !measuredAt.isAfter(startedAt)) {
      return null;
    }
    final session = BandSleepSession(
      startedAt: startedAt,
      endedAt: measuredAt,
      deepMin: sleepDeepMin ?? 0,
      lightMin: sleepLightMin ?? 0,
      awakeMin: sleepAwakeMin ?? 0,
      remMin: sleepRemMin ?? 0,
      score: sleepScore,
      segments: sleepSegments,
    );
    return BandSleepPolicy.isPlausible(session) ? session : null;
  }

  double? get primaryValue {
    if (systolic != null) return systolic!.toDouble();
    if (value != null) return value!.toDouble();
    if (steps != null) return steps!.toDouble();
    return null;
  }

  static BandRecord fromMetric(BandMetric metric) => BandRecord(
    type: typeOf(metric.type),
    measuredAt: metric.timestamp,
    source: BandRecordSource.live,
    value: metric.type == BandMetricType.bloodPressure ? null : metric.value,
    systolic: metric.systolic,
    diastolic: metric.diastolic,
  );

  static List<BandRecord> fromHistory(HistorySyncEvent event) {
    if (event.kind != HistorySyncKind.record || event.bucketAt == null) {
      return const [];
    }
    final measuredAt = event.bucketAt!;
    final sleepDeepMin = event.sleepDeepMin ?? 0;
    final sleepLightMin = event.sleepLightMin ?? 0;
    final sleepAwakeMin = event.sleepAwakeMin ?? 0;
    final sleepRemMin = event.sleepRemMin ?? 0;
    final hasSleep =
        event.sleepDeepMin != null ||
        event.sleepLightMin != null ||
        event.sleepRemMin != null;
    final sleepStartedAt = event.sleepStartedAt ?? measuredAt;
    final wakeAt =
        event.sleepEndedAt ??
        sleepStartedAt.add(
          Duration(
            minutes: sleepDeepMin + sleepLightMin + sleepRemMin + sleepAwakeMin,
          ),
        );
    return [
      if (event.hr != null)
        BandRecord(
          type: 'heart_rate',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.hr,
        ),
      if (event.spo2 != null)
        BandRecord(
          type: 'spo2',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.spo2,
        ),
      if (event.steps != null)
        BandRecord(
          type: 'steps',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          steps: event.steps,
        ),
      if (event.systolic != null && event.diastolic != null)
        BandRecord(
          type: 'blood_pressure',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          systolic: event.systolic,
          diastolic: event.diastolic,
        ),
      if (event.temperature != null)
        BandRecord(
          type: 'temperature',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.temperature,
        ),
      if (event.stress != null)
        BandRecord(
          type: 'stress',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.stress,
        ),
      if (event.hrv != null && event.hrv! > 0)
        BandRecord(
          type: 'hrv',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.hrv,
          hrv: event.hrv,
        ),
      if (event.met != null && event.met! > 0)
        BandRecord(
          type: 'met',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.met,
        ),
      if (event.sleepDeepMin != null)
        BandRecord(
          type: 'sleep_deep',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.sleepDeepMin,
        ),
      if (event.sleepLightMin != null)
        BandRecord(
          type: 'sleep_light',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.sleepLightMin,
        ),
      if (event.sleepAwakeMin != null)
        BandRecord(
          type: 'sleep_awake',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.sleepAwakeMin,
        ),
      if (event.sleepScore != null)
        BandRecord(
          type: 'sleep_score',
          measuredAt: measuredAt,
          source: BandRecordSource.origin,
          value: event.sleepScore,
        ),
      if (hasSleep)
        BandRecord(
          type: 'sleep',
          measuredAt: wakeAt,
          source: BandRecordSource.origin,
          sleepStartedAt: sleepStartedAt,
          sleepDeepMin: sleepDeepMin,
          sleepLightMin: sleepLightMin,
          sleepAwakeMin: sleepAwakeMin,
          sleepRemMin: sleepRemMin,
          sleepScore: event.sleepScore,
          sleepSegments: event.sleepSegments,
        ),
    ];
  }

  static String typeOf(BandMetricType type) => switch (type) {
    BandMetricType.heartRate => 'heart_rate',
    BandMetricType.spo2 => 'spo2',
    BandMetricType.bloodPressure => 'blood_pressure',
    BandMetricType.temperature => 'temperature',
    BandMetricType.stress => 'stress',
  };
}
