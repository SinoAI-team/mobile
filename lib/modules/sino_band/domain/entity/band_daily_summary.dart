import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_segment.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';

class BandDailySummary {
  const BandDailySummary({
    required this.date,
    this.steps,
    this.distanceM,
    this.caloriesKcal,
    this.sleepDeepMin,
    this.sleepLightMin,
    this.sleepAwakeMin,
    this.sleepRemMin,
    this.sleepScore,
    this.sleepSegments = const <BandSleepSegment>[],
    this.sleepSessions = const <BandSleepSession>[],
    this.sleepInferredAwakeMin = 0,
  });

  final DateTime date;
  final int? steps;
  final double? distanceM;
  final double? caloriesKcal;
  final int? sleepDeepMin;
  final int? sleepLightMin;
  final int? sleepAwakeMin;
  final int? sleepRemMin;
  final int? sleepScore;
  final List<BandSleepSegment> sleepSegments;
  final List<BandSleepSession> sleepSessions;
  final int sleepInferredAwakeMin;

  int? get sleepAsleepMin {
    if (sleepDeepMin == null && sleepLightMin == null && sleepRemMin == null) {
      return null;
    }
    return (sleepDeepMin ?? 0) + (sleepLightMin ?? 0) + (sleepRemMin ?? 0);
  }
}
