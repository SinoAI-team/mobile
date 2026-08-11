import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/date_picker/date_picker_helper.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_sleep_session.dart';
import 'package:sinoai/modules/sino_band/domain/usecase/load_band_detail_usecase.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/band_detail_share.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_shell.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_sleep_detail_content.dart';

const _k = AppLocaleKeys.sino_band;

class UnifiedSleepDetailPage extends StatefulWidget {
  const UnifiedSleepDetailPage({super.key});

  @override
  State<UnifiedSleepDetailPage> createState() => _UnifiedSleepDetailPageState();
}

class _UnifiedSleepDetailPageState extends State<UnifiedSleepDetailPage> {
  String? _lastAnalysisKey;

  void _onSleepDataChanged(
    BuildContext context,
    BandDetailDayState detailState,
    SleepSummary? liveSleep,
  ) {
    if (!detailState.isToday) {
      _lastAnalysisKey = null;
      context.read<BandFitnessAnalysisBloc>().add(
        const BandFitnessAnalysisEvent.clear(),
      );
      return;
    }
    final measurement = _sleepMeasurement(detailState, liveSleep);
    if (measurement == null) return;
    final key = _measurementKey(measurement);
    if (_lastAnalysisKey == key) return;
    _lastAnalysisKey = key;
    context.read<BandFitnessAnalysisBloc>().add(
      BandFitnessAnalysisEvent.analyze(measurement),
    );
  }

  BandFitnessMeasurement? _sleepMeasurement(
    BandDetailDayState detailState,
    SleepSummary? liveSleep,
  ) {
    final daily = detailState.snapshot?.dailySummary;
    final dailySessions = daily?.sleepSessions ?? const [];
    final scopedLiveSleep = liveSleep?.forDay(detailState.selectedDate);
    final liveSessions = scopedLiveSleep?.sessions;
    final sessions = dailySessions.isNotEmpty
        ? dailySessions
        : (liveSessions ?? const []);
    if (sessions.isNotEmpty) {
      final aggregate = BandSleepPolicy.aggregateDay(
        sessions,
        detailState.selectedDate,
      );
      if (aggregate.episodes.isEmpty || aggregate.asleepMin <= 0) return null;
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

    // Older stored rows may contain stage totals and timestamped segments but
    // no session objects. They still represent one completed sleep aggregate.
    final segments = daily?.sleepSegments ?? scopedLiveSleep?.segments ?? [];
    if (segments.isEmpty) return null;
    final deep = daily?.sleepDeepMin ?? scopedLiveSleep?.deepMin ?? 0;
    final light = daily?.sleepLightMin ?? scopedLiveSleep?.lightMin ?? 0;
    final rem = daily?.sleepRemMin ?? scopedLiveSleep?.remMin ?? 0;
    final awake = daily?.sleepAwakeMin ?? scopedLiveSleep?.awakeMin ?? 0;
    final measuredAt = segments
        .map((segment) => segment.endedAt)
        .reduce((left, right) => left.isAfter(right) ? left : right);
    final totalMinutes = deep + light + rem;
    if (totalMinutes <= 0) return null;
    return BandFitnessMeasurement.sleep(
      measuredAt: measuredAt,
      totalMinutes: totalMinutes,
      deepMinutes: deep,
      lightMinutes: light,
      remMinutes: rem,
      awakeMinutes: awake,
      vendorSleepQuality: daily?.sleepScore ?? scopedLiveSleep?.score,
    );
  }

  String _measurementKey(BandFitnessMeasurement measurement) => [
    measurement.measuredAt.toIso8601String(),
    measurement.totalMinutes,
    measurement.deepMinutes,
    measurement.lightMinutes,
    measurement.remMinutes,
    measurement.awakeMinutes,
    measurement.vendorSleepQuality,
  ].join(':');

  void _onDateTap(BuildContext context) {
    final bloc = context.read<BandDetailDayBloc>();
    unawaited(
      DatePickerHelper.showPlatformDatePicker(
        context: context,
        initialDateStr: bloc.state.selectedDate.toIso8601String(),
        isPastPicker: true,
        firstDateOverride: DateTime.now().subtract(const Duration(days: 90)),
        lastDateOverride: BandDetailDatePolicy.dateOnly(DateTime.now()),
        title: _k.detailUiChooseDate.tr(),
        onSelect: (_, date) => bloc.add(BandDetailDayEvent.dateSelected(date)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SinoBandConnectionBloc>.value(
          value: serviceLocator<SinoBandConnectionBloc>(),
        ),
        BlocProvider<BandDetailDayBloc>(
          create: (_) => BandDetailDayBloc(
            loadDetail: serviceLocator<LoadBandDetailUseCase>(),
            kind: BandDetailKind.sleep,
          ),
        ),
        BlocProvider<BandFitnessAnalysisBloc>(
          create: (_) => serviceLocator<BandFitnessAnalysisBloc>(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<BandDetailDayBloc, BandDetailDayState>(
            listenWhen: (previous, current) =>
                previous.selectedDate != current.selectedDate ||
                previous.snapshot != current.snapshot,
            listener: (context, state) => _onSleepDataChanged(
              context,
              state,
              context.read<SinoBandConnectionBloc>().state.sleep,
            ),
          ),
          BlocListener<SinoBandConnectionBloc, SinoBandConnectionState>(
            listenWhen: (previous, current) => previous.sleep != current.sleep,
            listener: (context, state) => _onSleepDataChanged(
              context,
              context.read<BandDetailDayBloc>().state,
              state.sleep,
            ),
          ),
        ],
        child: BlocBuilder<BandDetailDayBloc, BandDetailDayState>(
          builder: (context, state) => BandDetailPageShell(
            title: _k.metricsSleep.tr(),
            selectedDate: state.selectedDate,
            previousDayLabel: _k.detailUiPreviousDay.tr(),
            nextDayLabel: _k.detailUiNextDay.tr(),
            calendarLabel: _k.detailUiChooseDate.tr(),
            shareLabel: _k.detailUiShare.tr(),
            onShare: state.snapshot?.hasData == true
                ? () => unawaited(
                    BandDetailShare.share(
                      context: context,
                      metric: _k.metricsSleep.tr(),
                      unit: '',
                      snapshot: state.snapshot!,
                    ),
                  )
                : null,
            onPreviousDay: () => context.read<BandDetailDayBloc>().add(
              const BandDetailDayEvent.previousDayRequested(),
            ),
            onNextDay: () => context.read<BandDetailDayBloc>().add(
              const BandDetailDayEvent.nextDayRequested(),
            ),
            onDateTap: () => _onDateTap(context),
            child: BlocBuilder<SinoBandConnectionBloc, SinoBandConnectionState>(
              builder: (context, connection) =>
                  BlocBuilder<
                    BandFitnessAnalysisBloc,
                    BandFitnessAnalysisState
                  >(
                    builder: (context, analysisState) => BandSleepDetailContent(
                      state: state,
                      liveSleep: state.isToday ? connection.sleep : null,
                      analysisState: analysisState,
                      historyMeasurement: state.isToday
                          ? null
                          : _sleepMeasurement(state, null),
                      onHistoryAnalyze: (measurement) => context
                          .read<BandFitnessAnalysisBloc>()
                          .add(BandFitnessAnalysisEvent.analyze(measurement)),
                      onAnalysisRetry: () => context
                          .read<BandFitnessAnalysisBloc>()
                          .add(const BandFitnessAnalysisEvent.retry()),
                      onRetry: () => context.read<BandDetailDayBloc>().add(
                        const BandDetailDayEvent.refreshed(),
                      ),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
