import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_segment.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/sino_metric_spec.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_duration_text.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_fitness_analysis_card.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_history_analysis_action.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;

class BandSleepDetailContent extends StatelessWidget {
  const BandSleepDetailContent({
    super.key,
    required this.state,
    required this.onRetry,
    this.liveSleep,
    this.analysisState = const BandFitnessAnalysisState(),
    this.onAnalysisRetry,
    this.historyMeasurement,
    this.onHistoryAnalyze,
  });

  final BandDetailDayState state;
  final SleepSummary? liveSleep;
  final VoidCallback onRetry;
  final BandFitnessAnalysisState analysisState;
  final VoidCallback? onAnalysisRetry;
  final BandFitnessMeasurement? historyMeasurement;
  final ValueChanged<BandFitnessMeasurement>? onHistoryAnalyze;

  String _duration(int? minutes) => minutes == null
      ? _k.displayUnavailable.tr()
      : _k.displayDurationHoursMinutes.tr(
          namedArgs: <String, String>{
            'hours': '${minutes ~/ 60}',
            'hour_unit': _k.hourShort.tr(),
            'minutes': '${minutes % 60}',
            'minute_unit': _k.minShort.tr(),
          },
        );

  String _quality(int? score) => score == null
      ? _k.displayUnavailable.tr()
      : score >= 80
      ? _k.detailUiQualityGood.tr()
      : score >= 50
      ? _k.detailUiQualityAverage.tr()
      : _k.detailUiQualityLow.tr();

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    if (state.isLoading && snapshot == null) return const BandDetailLoading();
    if (state.status == ActionStatus.isFailure && snapshot == null) {
      return BandDetailErrorState(
        message: state.errorMessage,
        onRetry: onRetry,
      );
    }
    final daily = snapshot?.dailySummary;
    final scopedLiveSleep = liveSleep?.forDay(state.selectedDate);
    final deep = daily?.sleepDeepMin ?? scopedLiveSleep?.deepMin;
    final light = daily?.sleepLightMin ?? scopedLiveSleep?.lightMin;
    final awake = daily?.sleepAwakeMin ?? scopedLiveSleep?.awakeMin;
    final rem = daily?.sleepRemMin ?? scopedLiveSleep?.remMin;
    final persistedSegments = daily?.sleepSegments.isNotEmpty == true
        ? daily!.sleepSegments
        : scopedLiveSleep?.segments ?? const <BandSleepSegment>[];
    final sessions = daily?.sleepSessions.isNotEmpty == true
        ? daily!.sleepSessions
        : scopedLiveSleep?.sessions ?? const <BandSleepSession>[];
    final episodes = BandSleepPolicy.buildEpisodes(sessions);
    final score = daily?.sleepScore ?? scopedLiveSleep?.score;
    final canonicalAsleep = episodes.isEmpty
        ? null
        : episodes.fold<int>(0, (sum, episode) => sum + episode.asleepMin);
    final legacyAsleep = deep == null && light == null
        ? null
        : (deep ?? 0) + (light ?? 0) + (rem ?? 0);
    final asleep = canonicalAsleep ?? (sessions.isEmpty ? legacyAsleep : null);
    if (asleep == null) {
      return BandDetailEmptyState(
        title: _k.detailUiNoDataTitle.tr(),
        description: _k.detailUiSleepNoDataDescription.tr(),
        icon: Icons.bedtime_rounded,
        color: bandDetailAccent,
      );
    }
    final persistedInferredAwake = daily?.sleepInferredAwakeMin ?? 0;
    final sleepEpisodes = episodes.isNotEmpty
        ? episodes
              .map(_SleepEpisodeViewData.fromEpisode)
              .toList(growable: false)
        : <_SleepEpisodeViewData>[
            _SleepEpisodeViewData.fromLegacySummary(
              deepMin: deep ?? 0,
              lightMin: light ?? 0,
              remMin: rem ?? 0,
              awakeMin: awake ?? 0,
              segments: persistedSegments,
              inferredAwakeMin: persistedInferredAwake,
            ),
          ];
    final trend = snapshot?.trend ?? const [];
    final average = trend.isEmpty
        ? null
        : trend.map((point) => point.value).reduce((a, b) => a + b) /
              trend.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        BandDetailSummaryPair(
          first: BandDetailSummaryCard(
            icon: Icons.bedtime_rounded,
            title: _k.detailUiSleepDuration.tr(),
            value: _duration(asleep),
            color: bandDetailAccent,
            metricIconColor: SinoMetricSpec.sleep.detailSummaryIconColor,
            valueWidget: BandDurationText(
              minutes: asleep,
              numberStyle: AppTextStyles.displayLBold(context),
              unitStyle: AppTextStyles.bodyMRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
          ),
          second: BandDetailSummaryCard(
            icon: Icons.stars_rounded,
            title: _k.sleepPageQuality.tr(),
            value: _quality(score),
            color: bandDetailAccent,
            metricIconColor: SinoMetricSpec.sleep.detailSummaryIconColor,
            valueStyle: AppTextStyles.headingMSemiBold(
              context,
            ).copyWith(color: textBlack),
            subtitle: score == null
                ? null
                : _k.displayPercentage.tr(
                    namedArgs: <String, String>{'value': '$score'},
                  ),
          ),
        ),
        const SizedBox(height: 14),
        BandDetailSectionCard(
          title: _k.detailUiSleepStages.tr(),
          icon: Icons.bed_rounded,
          child: Column(
            children: <Widget>[
              for (
                var index = 0;
                index < sleepEpisodes.length;
                index++
              ) ...<Widget>[
                _SleepEpisodeAnalysis(
                  key: ValueKey<String>('sleep_episode_$index'),
                  index: index,
                  episode: sleepEpisodes[index],
                  duration: _duration(sleepEpisodes[index].asleepMin),
                ),
                if (index < sleepEpisodes.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        BandDetailTrendCard(
          title: _k.detailUiWeeklyTrend.tr(),
          averageLabel: _k.detailUiWeeklyAverage.tr(),
          averageValue: _duration(average?.round()),
          points: trend,
          color: bandDetailAccent,
          chartColor: bandSleepDeep,
          noDataText: _k.historyNoData.tr(),
        ),
        if (!state.isToday &&
            historyMeasurement != null &&
            onHistoryAnalyze != null) ...<Widget>[
          const SizedBox(height: 14),
          BandDetailSectionCard(
            title: _k.fitnessAiTitle.tr(),
            icon: Icons.auto_awesome_rounded,
            child: BandHistoryAnalysisAction(
              measurement: historyMeasurement!,
              state: analysisState,
              title: DateFormat('d MMM yyyy').format(state.selectedDate),
              value: _duration(historyMeasurement!.totalMinutes),
              isDay: true,
              onAnalyze: () => onHistoryAnalyze!(historyMeasurement!),
              onRetry: onAnalysisRetry ?? () {},
            ),
          ),
        ],
        if (state.isToday &&
            analysisState.status != ActionStatus.pure) ...<Widget>[
          const SizedBox(height: 14),
          BandFitnessAnalysisCard(
            state: analysisState,
            onRetry: onAnalysisRetry ?? () {},
          ),
        ],
      ],
    );
  }
}

class _SleepEpisodeViewData {
  const _SleepEpisodeViewData({
    required this.startedAt,
    required this.endedAt,
    required this.deepMin,
    required this.lightMin,
    required this.awakeMin,
    required this.remMin,
    required this.inferredAwakeMin,
    required this.segments,
  });

  factory _SleepEpisodeViewData.fromEpisode(BandSleepEpisode episode) =>
      _SleepEpisodeViewData(
        startedAt: episode.startedAt,
        endedAt: episode.endedAt,
        deepMin: episode.deepMin,
        lightMin: episode.lightMin,
        awakeMin: episode.awakeMin,
        remMin: episode.remMin,
        inferredAwakeMin: episode.inferredAwakeMin,
        segments: episode.segments,
      );

  factory _SleepEpisodeViewData.fromLegacySummary({
    required int deepMin,
    required int lightMin,
    required int awakeMin,
    required int remMin,
    required int inferredAwakeMin,
    required List<BandSleepSegment> segments,
  }) {
    final sorted = segments.toList()
      ..sort((left, right) => left.startedAt.compareTo(right.startedAt));
    final inferredFromSegments = sorted
        .where((segment) => segment.isInferred)
        .fold<int>(0, (sum, segment) => sum + segment.durationMin);
    return _SleepEpisodeViewData(
      startedAt: sorted.isEmpty ? null : sorted.first.startedAt,
      endedAt: sorted.isEmpty
          ? null
          : sorted
                .map((segment) => segment.endedAt)
                .reduce((left, right) => left.isAfter(right) ? left : right),
      deepMin: deepMin,
      lightMin: lightMin,
      awakeMin: awakeMin,
      remMin: remMin,
      inferredAwakeMin: inferredAwakeMin > 0
          ? inferredAwakeMin
          : inferredFromSegments,
      segments: sorted,
    );
  }

  final DateTime? startedAt;
  final DateTime? endedAt;
  final int deepMin;
  final int lightMin;
  final int awakeMin;
  final int remMin;
  final int inferredAwakeMin;
  final List<BandSleepSegment> segments;

  int get asleepMin => deepMin + lightMin + remMin;

  int get trackedMin => asleepMin + awakeMin;
}

class _SleepEpisodeAnalysis extends StatelessWidget {
  const _SleepEpisodeAnalysis({
    super.key,
    required this.index,
    required this.episode,
    required this.duration,
  });

  final int index;
  final _SleepEpisodeViewData episode;
  final String duration;

  @override
  Widget build(BuildContext context) {
    final title = _k.sleepPageSession.tr(
      namedArgs: <String, String>{'number': '${index + 1}'},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SleepEpisodeHeader(
          title: title,
          duration: duration,
          durationKey: ValueKey<String>('sleep_session_duration_$index'),
        ),
        const SizedBox(height: 8),
        if (episode.segments.isNotEmpty)
          _SleepTimeline(
            key: ValueKey<String>('sleep_session_timeline_$index'),
            segments: episode.segments,
          )
        else
          _StageBar(
            key: ValueKey<String>('sleep_session_stage_bar_$index'),
            deep: episode.deepMin,
            light: episode.lightMin,
            rem: episode.remMin,
            awake: episode.awakeMin,
            startedAt: episode.startedAt,
            endedAt: episode.endedAt,
          ),
        if (episode.inferredAwakeMin > 0) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            _k.sleepPageInferredAwake.tr(
              namedArgs: <String, String>{
                'minutes': '${episode.inferredAwakeMin}',
                'minute_unit': _k.minShort.tr(),
              },
            ),
            style: AppTextStyles.bodySRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
        ],
        const SizedBox(height: 22),
        _StageRow(
          key: ValueKey<String>('sleep_session_${index}_stage_awake'),
          color: bandWarning,
          label: _k.sleepPageAwake.tr(),
          minutes: episode.awakeMin,
          total: episode.trackedMin,
        ),
        const SizedBox(height: 14),
        _StageRow(
          key: ValueKey<String>('sleep_session_${index}_stage_light'),
          color: bandSleepLight,
          label: _k.sleepPageLight.tr(),
          minutes: episode.lightMin,
          total: episode.trackedMin,
        ),
        const SizedBox(height: 14),
        _StageRow(
          key: ValueKey<String>('sleep_session_${index}_stage_rem'),
          color: bandBlue,
          label: _k.sleepPageRem.tr(),
          minutes: episode.remMin,
          total: episode.trackedMin,
        ),
        const SizedBox(height: 14),
        _StageRow(
          key: ValueKey<String>('sleep_session_${index}_stage_deep'),
          color: bandSleepDeep,
          label: _k.sleepPageDeep.tr(),
          minutes: episode.deepMin,
          total: episode.trackedMin,
        ),
      ],
    );
  }
}

class _SleepEpisodeHeader extends StatelessWidget {
  const _SleepEpisodeHeader({
    required this.title,
    required this.duration,
    required this.durationKey,
  });

  final String title;
  final String duration;
  final Key durationKey;

  @override
  Widget build(BuildContext context) {
    final titleText = Text(title, style: AppTextStyles.bodyMSemiBold(context));
    final durationText = Text(
      duration,
      key: durationKey,
      textAlign: TextAlign.end,
      style: AppTextStyles.bodyMSemiBold(context),
    );
    final isCompact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[titleText, const SizedBox(height: 4), durationText],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: titleText),
        const SizedBox(width: 12),
        Flexible(child: durationText),
      ],
    );
  }
}

class _StageBar extends StatelessWidget {
  const _StageBar({
    super.key,
    required this.deep,
    required this.light,
    required this.rem,
    required this.awake,
    required this.startedAt,
    required this.endedAt,
  });
  final int deep;
  final int light;
  final int rem;
  final int awake;
  final DateTime? startedAt;
  final DateTime? endedAt;

  @override
  Widget build(BuildContext context) {
    final stages = <({Color color, int minutes})>[
      (color: bandWarning, minutes: awake),
      (color: bandSleepLight, minutes: light),
      (color: bandBlue, minutes: rem),
      (color: bandSleepDeep, minutes: deep),
    ].where((stage) => stage.minutes > 0);
    return Column(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 22,
            child: Row(
              children: <Widget>[
                for (final stage in stages)
                  Expanded(
                    flex: stage.minutes,
                    child: ColoredBox(color: stage.color),
                  ),
              ],
            ),
          ),
        ),
        if (startedAt != null && endedAt != null) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _SleepTimeLabel(date: startedAt!),
              _SleepTimeLabel(date: endedAt!),
            ],
          ),
        ],
      ],
    );
  }
}

class _SleepTimeline extends StatelessWidget {
  const _SleepTimeline({super.key, required this.segments});

  final List<BandSleepSegment> segments;

  Color _color(BandSleepStage stage) => switch (stage) {
    BandSleepStage.awake => bandWarning,
    BandSleepStage.insomnia => bandWarning,
    BandSleepStage.rem => bandBlue,
    BandSleepStage.light => bandSleepLight,
    BandSleepStage.deep => bandSleepDeep,
  };

  double _top(BandSleepStage stage) => switch (stage) {
    BandSleepStage.awake => 0,
    BandSleepStage.insomnia => 0,
    BandSleepStage.rem => 18,
    BandSleepStage.light => 36,
    BandSleepStage.deep => 54,
  };

  @override
  Widget build(BuildContext context) {
    final sorted = [...segments]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final startedAt = sorted.first.startedAt;
    final endedAt = sorted
        .map((segment) => segment.endedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final totalMinutes = endedAt.difference(startedAt).inMinutes.clamp(1, 1440);
    return Column(
      children: <Widget>[
        SizedBox(
          height: 70,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: <Widget>[
                for (final segment in sorted)
                  Positioned(
                    left:
                        constraints.maxWidth *
                        segment.startedAt.difference(startedAt).inMinutes /
                        totalMinutes,
                    top: _top(segment.stage),
                    width:
                        (constraints.maxWidth *
                                segment.durationMin /
                                totalMinutes)
                            .clamp(2, constraints.maxWidth),
                    height: 14,
                    child: Semantics(
                      key: segment.isInferred
                          ? const ValueKey<String>(
                              'sleep_inferred_awake_segment',
                            )
                          : null,
                      label: segment.isInferred
                          ? _k.sleepPageInferredAwake.tr(
                              namedArgs: <String, String>{
                                'minutes': '${segment.durationMin}',
                                'minute_unit': _k.minShort.tr(),
                              },
                            )
                          : null,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: segment.isInferred
                              ? _color(segment.stage).withValues(alpha: 0.38)
                              : _color(segment.stage),
                          border: segment.isInferred
                              ? Border.all(color: bandWarning)
                              : null,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            _SleepTimeLabel(date: startedAt),
            _SleepTimeLabel(date: endedAt),
          ],
        ),
      ],
    );
  }
}

class _SleepTimeLabel extends StatelessWidget {
  const _SleepTimeLabel({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Text(
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}',
    style: AppTextStyles.bodySRegular(context).copyWith(color: stormGrey),
  );
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    super.key,
    required this.color,
    required this.label,
    required this.minutes,
    required this.total,
  });
  final Color color;
  final String label;
  final int minutes;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0 : (minutes / total * 100).round();
    final duration = BandDurationText(
      minutes: minutes,
      numberStyle: AppTextStyles.bodyLSemiBold(context),
      unitStyle: AppTextStyles.descriptionMRegular(
        context,
      ).copyWith(color: stormGrey),
      textAlign: TextAlign.end,
    );
    final labelRow = Row(
      children: <Widget>[
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: AppTextStyles.bodyLRegular(context)),
        ),
        Flexible(
          child: Text(
            _k.displayPercentage.tr(
              namedArgs: <String, String>{'value': '$percent'},
            ),
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
        ),
      ],
    );
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (MediaQuery.sizeOf(context).width < 360 || textScale > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          labelRow,
          const SizedBox(height: 6),
          Align(alignment: Alignment.centerRight, child: duration),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: labelRow),
        const SizedBox(width: 14),
        Flexible(child: duration),
      ],
    );
  }
}
