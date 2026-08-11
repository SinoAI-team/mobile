import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/date_picker/date_picker_helper.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';
import 'package:sinoai/modules/sino_band/domain/usecase/load_band_detail_usecase.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/band_detail_share.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/sino_metric_spec.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_shell.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_fitness_analysis_card.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_history_analysis_action.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_line_chart.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;
const _metColor = bandDetailAccent;
const _metChartColor = bandMint;

class MetDetailPage extends StatefulWidget {
  const MetDetailPage({super.key});

  @override
  State<MetDetailPage> createState() => _MetDetailPageState();
}

class _MetDetailPageState extends State<MetDetailPage> {
  String? _lastAnalysisKey;

  void _onMetDataChanged(BuildContext context, BandDetailDayState state) {
    if (!state.isToday) {
      _clearAnalysis(context);
      return;
    }
    final record = _latestMetRecord(state.snapshot?.records ?? const []);
    final value = record?.value?.toDouble();
    if (record == null || value == null) {
      _clearAnalysis(context);
      return;
    }
    final measurement = BandFitnessMeasurement.met(
      measuredAt: record.measuredAt,
      value: value,
      // MET is derived by the app from each step-cadence poll. It is an
      // instantaneous estimate; no accumulated duration is available here.
      mode: BandFitnessMetMode.instantaneous,
    );
    final key = _measurementKey(measurement);
    if (_lastAnalysisKey == key) return;
    _lastAnalysisKey = key;
    context.read<BandFitnessAnalysisBloc>().add(
      BandFitnessAnalysisEvent.analyze(measurement),
    );
  }

  void _clearAnalysis(BuildContext context) {
    _lastAnalysisKey = null;
    context.read<BandFitnessAnalysisBloc>().add(
      const BandFitnessAnalysisEvent.clear(),
    );
  }

  BandRecord? _latestMetRecord(Iterable<BandRecord> records) {
    BandRecord? latest;
    for (final record in records) {
      if (record.type != 'met' || record.value == null) continue;
      if (latest == null || record.measuredAt.isAfter(latest.measuredAt)) {
        latest = record;
      }
    }
    return latest;
  }

  String _measurementKey(BandFitnessMeasurement measurement) =>
      '${measurement.measuredAt.toIso8601String()}:${measurement.value}';

  BandFitnessMeasurement? _historicalMetMeasurement(BandDetailDayState state) {
    if (state.isToday) return null;
    final record = _latestMetRecord(state.snapshot?.records ?? const []);
    if (record == null) return null;
    return BandFitnessMeasurement.tryFromHistoricalRecord(
      record,
      metMode: BandFitnessMetMode.instantaneous,
    );
  }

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
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: <BlocProvider<dynamic>>[
      BlocProvider<BandDetailDayBloc>(
        create: (_) => BandDetailDayBloc(
          loadDetail: serviceLocator<LoadBandDetailUseCase>(),
          kind: BandDetailKind.met,
        ),
      ),
      BlocProvider<BandFitnessAnalysisBloc>(
        create: (_) => serviceLocator<BandFitnessAnalysisBloc>(),
      ),
    ],
    child: MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<BandDetailDayBloc, BandDetailDayState>(
          listenWhen: (previous, current) =>
              previous.selectedDate != current.selectedDate ||
              previous.snapshot != current.snapshot,
          listener: _onMetDataChanged,
        ),
      ],
      child: BlocBuilder<BandDetailDayBloc, BandDetailDayState>(
        builder: (context, state) => BandDetailPageShell(
          title: _k.metricsMet.tr(),
          selectedDate: state.selectedDate,
          previousDayLabel: _k.detailUiPreviousDay.tr(),
          nextDayLabel: _k.detailUiNextDay.tr(),
          calendarLabel: _k.detailUiChooseDate.tr(),
          shareLabel: _k.detailUiShare.tr(),
          onShare: state.snapshot?.hasData == true
              ? () => unawaited(
                  BandDetailShare.share(
                    context: context,
                    metric: _k.metricsMet.tr(),
                    unit: 'MET',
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
          child: BlocBuilder<BandFitnessAnalysisBloc, BandFitnessAnalysisState>(
            builder: (context, analysisState) => _MetContent(
              state: state,
              analysisState: analysisState,
              historyMeasurement: _historicalMetMeasurement(state),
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
  );
}

class _MetContent extends StatelessWidget {
  const _MetContent({
    required this.state,
    required this.onRetry,
    required this.analysisState,
    required this.onAnalysisRetry,
    required this.historyMeasurement,
    required this.onHistoryAnalyze,
  });

  final BandDetailDayState state;
  final VoidCallback onRetry;
  final BandFitnessAnalysisState analysisState;
  final VoidCallback onAnalysisRetry;
  final BandFitnessMeasurement? historyMeasurement;
  final ValueChanged<BandFitnessMeasurement> onHistoryAnalyze;

  String _format(double? value) =>
      value == null ? _k.displayUnavailable.tr() : value.toStringAsFixed(1);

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
    if (snapshot?.hasData != true) {
      return BandDetailEmptyState(
        title: _k.detailUiNoDataTitle.tr(),
        description: _k.metNoDataDescription.tr(),
        icon: Icons.local_fire_department_outlined,
        color: _metColor,
      );
    }
    final statistics = snapshot!.statistics;
    final chartRecords = snapshot.records
        .where((record) => record.primaryValue != null)
        .toList();
    final samples = chartRecords.map((record) => record.primaryValue!).toList();
    final sampleTimes = chartRecords
        .map((record) => record.measuredAt)
        .toList();
    final trend = snapshot.trend;
    final trendAverage = trend.isEmpty
        ? null
        : trend.map((point) => point.value).reduce((a, b) => a + b) /
              trend.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        BandDetailSummaryPair(
          first: BandDetailSummaryCard(
            icon: Icons.local_fire_department_outlined,
            title: _k.detailUiLatest.tr(),
            value: _format(statistics?.latest),
            unit: 'MET',
            color: _metColor,
            metricIconColor: SinoMetricSpec.met.detailSummaryIconColor,
            subtitle: _k.metAutomatic.tr(),
          ),
          second: BandDetailSummaryCard(
            icon: Icons.analytics_outlined,
            title: _k.detailAverage.tr(),
            value: _format(statistics?.average),
            unit: 'MET',
            color: _metColor,
            metricIconColor: SinoMetricSpec.met.detailSummaryIconColor,
            subtitle: _k.detailUiReadingsCount.tr(
              namedArgs: <String, String>{'count': '${statistics?.count ?? 0}'},
            ),
          ),
        ),
        const SizedBox(height: 14),
        BandDetailSectionCard(
          title: _k.metHowCalculated.tr(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.directions_walk_rounded, color: _metColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _k.metAutomaticDescription.tr(),
                  style: AppTextStyles.bodyMRegular(
                    context,
                  ).copyWith(color: stormGrey, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        BandDetailSectionCard(
          title: _k.detailUiDailyOverview.tr(),
          child: MetricLineChart(
            samples: samples,
            sampleTimes: sampleTimes,
            color: _metChartColor,
            height: 170,
            isMeasuring: false,
            minLabel: _format(statistics?.minimum),
            maxLabel: _format(statistics?.maximum),
          ),
        ),
        const SizedBox(height: 14),
        BandDetailTrendCard(
          title: _k.detailUiWeeklyTrend.tr(),
          averageLabel: _k.detailUiWeeklyAverage.tr(),
          averageValue: _format(trendAverage),
          unit: 'MET',
          points: trend,
          color: _metColor,
          chartColor: _metChartColor,
          noDataText: _k.historyNoData.tr(),
        ),
        if (!state.isToday && historyMeasurement != null) ...<Widget>[
          const SizedBox(height: 14),
          BandDetailSectionCard(
            title: _k.fitnessAiTitle.tr(),
            icon: Icons.auto_awesome_rounded,
            child: BandHistoryAnalysisAction(
              measurement: historyMeasurement!,
              state: analysisState,
              title: DateFormat(
                'd MMM yyyy, HH:mm',
              ).format(historyMeasurement!.measuredAt),
              value: _format(historyMeasurement!.value?.toDouble()),
              onAnalyze: () => onHistoryAnalyze(historyMeasurement!),
              onRetry: onAnalysisRetry,
            ),
          ),
        ],
        if (state.isToday &&
            analysisState.status != ActionStatus.pure) ...<Widget>[
          const SizedBox(height: 14),
          BandFitnessAnalysisCard(
            state: analysisState,
            onRetry: onAnalysisRetry,
          ),
        ],
      ],
    );
  }
}
