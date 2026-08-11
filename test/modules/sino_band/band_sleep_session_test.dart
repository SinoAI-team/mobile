import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_segment.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';

void main() {
  group('BandSleepPolicy', () {
    test('assigns a cross-midnight sleep only to the wake-up date', () {
      final session = BandSleepSession(
        startedAt: DateTime(2026, 7, 14, 23, 40),
        endedAt: DateTime(2026, 7, 15, 6, 30),
        deepMin: 120,
        lightMin: 270,
        awakeMin: 0,
        remMin: 20,
      );

      final wakeDay = BandSleepPolicy.aggregateDay(<BandSleepSession>[
        session,
      ], DateTime(2026, 7, 15));
      final startDay = BandSleepPolicy.aggregateDay(<BandSleepSession>[
        session,
      ], DateTime(2026, 7, 14));

      expect(wakeDay.sessions, <BandSleepSession>[session]);
      expect(wakeDay.asleepMin, 410);
      expect(wakeDay.awakeMin, 0);
      expect(startDay.sessions, isEmpty);
      expect(startDay.asleepMin, 0);
    });

    test(
      'joins two same-night sessions and exposes the gap as inferred awake',
      () {
        final first = BandSleepSession(
          startedAt: DateTime(2026, 7, 14, 23, 40),
          endedAt: DateTime(2026, 7, 15, 3, 45),
          deepMin: 80,
          lightMin: 150,
          awakeMin: 15,
          segments: <BandSleepSegment>[
            BandSleepSegment(
              stage: BandSleepStage.light,
              startedAt: DateTime(2026, 7, 14, 23, 40),
              durationMin: 230,
            ),
            BandSleepSegment(
              stage: BandSleepStage.awake,
              startedAt: DateTime(2026, 7, 15, 3, 30),
              durationMin: 15,
            ),
          ],
        );
        final second = BandSleepSession(
          startedAt: DateTime(2026, 7, 15, 4),
          endedAt: DateTime(2026, 7, 15, 6, 35),
          deepMin: 50,
          lightMin: 100,
          awakeMin: 0,
          remMin: 5,
        );

        final day = BandSleepPolicy.aggregateDay(<BandSleepSession>[
          second,
          first,
        ], DateTime(2026, 7, 15));
        final inferred = day.segments.singleWhere(
          (segment) => segment.isInferred,
        );

        expect(day.episodes, hasLength(1));
        expect(day.sessions, <BandSleepSession>[first, second]);
        expect(day.asleepMin, 385);
        expect(day.awakeMin, 30);
        expect(day.inferredAwakeMin, 15);
        expect(inferred.stage, BandSleepStage.awake);
        expect(inferred.startedAt, DateTime(2026, 7, 15, 3, 45));
        expect(inferred.endedAt, DateTime(2026, 7, 15, 4));
      },
    );

    test('deduplicates sub-second jitter and splits gaps over 60 minutes', () {
      BandSleepSession session(DateTime start, DateTime end) =>
          BandSleepSession(
            startedAt: start,
            endedAt: end,
            deepMin: 30,
            lightMin: 30,
            awakeMin: 0,
          );
      final first = session(
        DateTime(2026, 7, 15, 1, 0, 0, 125),
        DateTime(2026, 7, 15, 2, 0, 0, 125),
      );
      final richerDuplicate = BandSleepSession(
        startedAt: DateTime(2026, 7, 15, 1, 0, 0, 875),
        endedAt: DateTime(2026, 7, 15, 2, 0, 0, 875),
        deepMin: 30,
        lightMin: 30,
        awakeMin: 0,
        segments: <BandSleepSegment>[
          BandSleepSegment(
            stage: BandSleepStage.deep,
            startedAt: first.startedAt,
            durationMin: 30,
          ),
        ],
      );
      final second = session(
        DateTime(2026, 7, 15, 3, 1),
        DateTime(2026, 7, 15, 4, 1),
      );

      final episodes = BandSleepPolicy.buildEpisodes(<BandSleepSession>[
        first,
        richerDuplicate,
        second,
      ]);

      expect(episodes, hasLength(2));
      expect(episodes.first.sessions, <BandSleepSession>[richerDuplicate]);
    });

    test(
      'collapses substantially overlapping copies of one physical sleep',
      () {
        final sparse = BandSleepSession(
          startedAt: DateTime(2026, 7, 14, 23, 58),
          endedAt: DateTime(2026, 7, 15, 7),
          deepMin: 66,
          lightMin: 259,
          awakeMin: 7,
          remMin: 83,
        );
        final rich = BandSleepSession(
          startedAt: DateTime(2026, 7, 15),
          endedAt: DateTime(2026, 7, 15, 7, 2),
          deepMin: 66,
          lightMin: 259,
          awakeMin: 7,
          remMin: 83,
          segments: <BandSleepSegment>[
            BandSleepSegment(
              stage: BandSleepStage.light,
              startedAt: DateTime(2026, 7, 15),
              durationMin: 259,
            ),
            BandSleepSegment(
              stage: BandSleepStage.rem,
              startedAt: DateTime(2026, 7, 15, 4, 19),
              durationMin: 83,
            ),
            BandSleepSegment(
              stage: BandSleepStage.deep,
              startedAt: DateTime(2026, 7, 15, 5, 42),
              durationMin: 66,
            ),
          ],
        );

        final aggregate = BandSleepPolicy.aggregateDay(<BandSleepSession>[
          sparse,
          rich,
        ], DateTime(2026, 7, 15));

        expect(aggregate.sessions, <BandSleepSession>[rich]);
        expect(aggregate.asleepMin, 408);
        expect(aggregate.awakeMin, 7);
      },
    );

    test('rejects a session whose tracked duration is grossly impossible', () {
      final invalid = BandSleepSession(
        startedAt: DateTime(2026, 7, 15),
        endedAt: DateTime(2026, 7, 15, 7),
        deepMin: 133,
        lightMin: 517,
        awakeMin: 1,
        remMin: 166,
      );

      expect(BandSleepPolicy.isPlausible(invalid), isFalse);
      expect(
        BandSleepPolicy.buildEpisodes(<BandSleepSession>[invalid]),
        isEmpty,
      );
    });

    test('keeps consecutive sessions with only a small boundary overlap', () {
      final first = BandSleepSession(
        startedAt: DateTime(2026, 7, 15),
        endedAt: DateTime(2026, 7, 15, 4),
        deepMin: 60,
        lightMin: 180,
        awakeMin: 0,
      );
      final second = BandSleepSession(
        startedAt: DateTime(2026, 7, 15, 3, 50),
        endedAt: DateTime(2026, 7, 15, 5),
        deepMin: 20,
        lightMin: 50,
        awakeMin: 0,
      );

      final episodes = BandSleepPolicy.buildEpisodes(<BandSleepSession>[
        first,
        second,
      ]);

      expect(episodes, hasLength(1));
      expect(episodes.single.sessions, <BandSleepSession>[first, second]);
      expect(episodes.single.asleepMin, 310);
    });

    test('keeps a 60 minute gap and splits any longer gap', () {
      BandSleepSession session(DateTime start, DateTime end) =>
          BandSleepSession(
            startedAt: start,
            endedAt: end,
            deepMin: 30,
            lightMin: 30,
            awakeMin: 0,
          );
      final first = session(DateTime(2026, 7, 15), DateTime(2026, 7, 15, 1));
      final atBoundary = session(
        DateTime(2026, 7, 15, 2),
        DateTime(2026, 7, 15, 3),
      );
      final overBoundary = session(
        DateTime(2026, 7, 15, 4, 0, 1),
        DateTime(2026, 7, 15, 5, 0, 1),
      );

      final joined = BandSleepPolicy.buildEpisodes(<BandSleepSession>[
        first,
        atBoundary,
      ]);
      final split = BandSleepPolicy.buildEpisodes(<BandSleepSession>[
        first,
        overBoundary,
      ]);

      expect(joined, hasLength(1));
      expect(joined.single.inferredAwakeMin, 60);
      expect(split, hasLength(2));
      expect(split.first.inferredAwakeMin, 0);
      expect(split.last.inferredAwakeMin, 0);
    });
  });
}
