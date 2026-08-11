import 'package:equatable/equatable.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_segment.dart';

/// One uninterrupted sleep result reported by the band SDK.
///
/// Timestamps are canonical identifiers for a session. Storage may serialize
/// them as UTC, while day grouping always uses [endedAt] in local time.
class BandSleepSession extends Equatable {
  const BandSleepSession({
    required this.startedAt,
    required this.endedAt,
    required this.deepMin,
    required this.lightMin,
    required this.awakeMin,
    this.remMin = 0,
    this.score,
    this.segments = const <BandSleepSegment>[],
  });

  final DateTime startedAt;
  final DateTime endedAt;
  final int deepMin;
  final int lightMin;
  final int awakeMin;
  final int remMin;
  final int? score;
  final List<BandSleepSegment> segments;

  int get asleepMin => deepMin + lightMin + remMin;

  int get trackedMin => asleepMin + awakeMin;

  Duration get elapsed => endedAt.difference(startedAt);

  @override
  List<Object?> get props => <Object?>[
    startedAt,
    endedAt,
    deepMin,
    lightMin,
    awakeMin,
    remMin,
    score,
    segments,
  ];
}

/// Sessions separated by no more than the continuation threshold.
class BandSleepEpisode extends Equatable {
  const BandSleepEpisode({
    required this.sessions,
    required this.segments,
    required this.deepMin,
    required this.lightMin,
    required this.awakeMin,
    required this.remMin,
    required this.inferredAwakeMin,
    this.score,
  });

  final List<BandSleepSession> sessions;
  final List<BandSleepSegment> segments;
  final int deepMin;
  final int lightMin;

  /// Vendor awake minutes plus the inferred gaps between sessions.
  final int awakeMin;
  final int remMin;
  final int inferredAwakeMin;
  final int? score;

  DateTime get startedAt => sessions.first.startedAt;

  DateTime get endedAt => sessions.last.endedAt;

  int get asleepMin => deepMin + lightMin + remMin;

  @override
  List<Object?> get props => <Object?>[
    sessions,
    segments,
    deepMin,
    lightMin,
    awakeMin,
    remMin,
    inferredAwakeMin,
    score,
  ];
}

class BandSleepDayAggregate extends Equatable {
  const BandSleepDayAggregate({
    required this.date,
    required this.episodes,
    required this.deepMin,
    required this.lightMin,
    required this.awakeMin,
    required this.remMin,
    required this.inferredAwakeMin,
    this.score,
  });

  final DateTime date;
  final List<BandSleepEpisode> episodes;
  final int deepMin;
  final int lightMin;
  final int awakeMin;
  final int remMin;
  final int inferredAwakeMin;
  final int? score;

  int get asleepMin => deepMin + lightMin + remMin;

  List<BandSleepSession> get sessions =>
      episodes.expand((episode) => episode.sessions).toList(growable: false);

  List<BandSleepSegment> get segments =>
      episodes.expand((episode) => episode.segments).toList(growable: false);

  @override
  List<Object?> get props => <Object?>[
    date,
    episodes,
    deepMin,
    lightMin,
    awakeMin,
    remMin,
    inferredAwakeMin,
    score,
  ];
}

/// Canonical sleep grouping policy shared by persistence and presentation.
abstract final class BandSleepPolicy {
  static const Duration continuationThreshold = Duration(minutes: 60);
  static const double duplicateOverlapRatio = 0.8;
  static const int minimumDurationToleranceMin = 15;

  /// Sleep identity follows the band SDK's finest stable precision: one second.
  static int epochSecond(DateTime value) =>
      value.toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

  static DateTime sleepDay(DateTime endedAt) {
    final local = endedAt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Vendor summaries can differ slightly from their start/end window because
  /// sleep stages are bucketed. A small tolerance is accepted, but an x2/x3
  /// stage total is never a valid physical session.
  static bool isPlausible(BandSleepSession session) {
    if (!session.endedAt.isAfter(session.startedAt) ||
        session.trackedMin <= 0) {
      return false;
    }
    final elapsedMin = session.elapsed.inMinutes;
    final relativeTolerance = elapsedMin ~/ 10;
    final toleranceMin = relativeTolerance > minimumDurationToleranceMin
        ? relativeTolerance
        : minimumDurationToleranceMin;
    return session.trackedMin <= elapsedMin + toleranceMin;
  }

  /// Two sessions that cover at least 80% of the shorter window cannot be two
  /// independent sleeps. This handles full-history and single-day SDK reads
  /// reporting the same night with slightly different boundaries.
  static bool isSamePhysicalSleep(
    BandSleepSession left,
    BandSleepSession right,
  ) {
    final overlapStart = left.startedAt.isAfter(right.startedAt)
        ? left.startedAt
        : right.startedAt;
    final overlapEnd = left.endedAt.isBefore(right.endedAt)
        ? left.endedAt
        : right.endedAt;
    if (!overlapEnd.isAfter(overlapStart)) return false;
    final overlapMs = overlapEnd.difference(overlapStart).inMilliseconds;
    final leftMs = left.elapsed.inMilliseconds;
    final rightMs = right.elapsed.inMilliseconds;
    final shorterMs = leftMs < rightMs ? leftMs : rightMs;
    return shorterMs > 0 && overlapMs / shorterMs >= duplicateOverlapRatio;
  }

  static List<BandSleepEpisode> buildEpisodes(
    Iterable<BandSleepSession> sessions, {
    Duration maxGap = continuationThreshold,
  }) {
    final normalized = _deduplicate(sessions);
    if (normalized.isEmpty) return const <BandSleepEpisode>[];

    final groups = <List<BandSleepSession>>[];
    var current = <BandSleepSession>[normalized.first];
    for (final session in normalized.skip(1)) {
      final previousEnd = current.last.endedAt;
      final gap = session.startedAt.difference(previousEnd);
      if (gap <= maxGap) {
        current.add(session);
      } else {
        groups.add(current);
        current = <BandSleepSession>[session];
      }
    }
    groups.add(current);
    return groups.map(_buildEpisode).toList(growable: false);
  }

  static BandSleepDayAggregate aggregateDay(
    Iterable<BandSleepSession> sessions,
    DateTime date,
  ) {
    final day = DateTime(date.year, date.month, date.day);
    final episodes = buildEpisodes(sessions)
        .where((episode) => sleepDay(episode.endedAt) == day)
        .toList(growable: false);
    final weightedScore = episodes.fold<int>(
      0,
      (sum, episode) => sum + (episode.score ?? 0) * episode.asleepMin,
    );
    final scoredAsleepMin = episodes.fold<int>(
      0,
      (sum, episode) => sum + (episode.score == null ? 0 : episode.asleepMin),
    );
    return BandSleepDayAggregate(
      date: day,
      episodes: episodes,
      deepMin: episodes.fold(0, (sum, episode) => sum + episode.deepMin),
      lightMin: episodes.fold(0, (sum, episode) => sum + episode.lightMin),
      awakeMin: episodes.fold(0, (sum, episode) => sum + episode.awakeMin),
      remMin: episodes.fold(0, (sum, episode) => sum + episode.remMin),
      inferredAwakeMin: episodes.fold(
        0,
        (sum, episode) => sum + episode.inferredAwakeMin,
      ),
      score: scoredAsleepMin == 0
          ? null
          : (weightedScore / scoredAsleepMin).round(),
    );
  }

  static List<BandSleepSession> _deduplicate(
    Iterable<BandSleepSession> sessions,
  ) {
    final sorted = sessions.where(isPlausible).toList()
      ..sort((left, right) => left.startedAt.compareTo(right.startedAt));
    final result = <BandSleepSession>[];
    for (final session in sorted) {
      final duplicateIndex = result.indexWhere(
        (existing) => isSamePhysicalSleep(existing, session),
      );
      if (duplicateIndex < 0) {
        result.add(session);
      } else if (quality(session) > quality(result[duplicateIndex])) {
        result[duplicateIndex] = session;
      }
    }
    result.sort((left, right) => left.startedAt.compareTo(right.startedAt));
    return result;
  }

  static int quality(BandSleepSession session) {
    final durationDelta = (session.elapsed.inMinutes - session.trackedMin)
        .abs()
        .clamp(0, 10000);
    return (isPlausible(session) ? 1000000000 : 0) +
        session.segments.length * 100000 +
        (10000 - durationDelta) * 10 +
        (session.score == null ? 0 : 1);
  }

  static BandSleepEpisode _buildEpisode(List<BandSleepSession> sessions) {
    final segments = <BandSleepSegment>[];
    var inferredAwakeMin = 0;
    for (var index = 0; index < sessions.length; index++) {
      final session = sessions[index];
      if (index > 0) {
        final previousEnd = sessions[index - 1].endedAt;
        final gapMin = session.startedAt.difference(previousEnd).inMinutes;
        if (gapMin > 0) {
          inferredAwakeMin += gapMin;
          segments.add(
            BandSleepSegment(
              stage: BandSleepStage.awake,
              startedAt: previousEnd,
              durationMin: gapMin,
              isInferred: true,
            ),
          );
        }
      }
      segments.addAll(session.segments);
    }
    segments.sort((left, right) => left.startedAt.compareTo(right.startedAt));

    final scoredSessions = sessions.where((session) => session.score != null);
    final scoredAsleepMin = scoredSessions.fold<int>(
      0,
      (sum, session) => sum + session.asleepMin,
    );
    final weightedScore = scoredSessions.fold<int>(
      0,
      (sum, session) => sum + session.score! * session.asleepMin,
    );
    return BandSleepEpisode(
      sessions: List<BandSleepSession>.unmodifiable(sessions),
      segments: List<BandSleepSegment>.unmodifiable(segments),
      deepMin: sessions.fold(0, (sum, session) => sum + session.deepMin),
      lightMin: sessions.fold(0, (sum, session) => sum + session.lightMin),
      awakeMin:
          sessions.fold(0, (sum, session) => sum + session.awakeMin) +
          inferredAwakeMin,
      remMin: sessions.fold(0, (sum, session) => sum + session.remMin),
      inferredAwakeMin: inferredAwakeMin,
      score: scoredAsleepMin == 0
          ? null
          : (weightedScore / scoredAsleepMin).round(),
    );
  }
}
