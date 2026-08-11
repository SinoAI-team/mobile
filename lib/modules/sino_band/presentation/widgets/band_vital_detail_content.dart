import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/interactions/w_button.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_state.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/sino_metric_spec.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_blood_pressure_chart.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_fitness_analysis_card.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_history_analysis_action.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_line_chart.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_status.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;

class BandVitalDetailContent extends StatelessWidget {
  const BandVitalDetailContent({
    super.key,
    required this.spec,
    required this.dayState,
    required this.metricState,
    required this.isConnected,
    required this.onRetry,
    required this.onMeasure,
    this.analysisState = const BandFitnessAnalysisState(),
    this.onAnalysisRetry,
    this.onHistoryAnalyze,
    this.initialValueText,
  });

  final SinoMetricSpec spec;
  final BandDetailDayState dayState;
  final MetricDetailState metricState;
  final bool isConnected;
  final VoidCallback onRetry;
  final VoidCallback onMeasure;
  final BandFitnessAnalysisState analysisState;
  final VoidCallback? onAnalysisRetry;
  final ValueChanged<BandFitnessMeasurement>? onHistoryAnalyze;
  final String? initialValueText;

  BandMetricType get _type => spec.liveType!;

  String get _unit => _type == BandMetricType.bloodPressure
      ? _k.displayUnitMmhg.tr()
      : spec.unit.isNotEmpty
      ? spec.unit.tr()
      : '';

  String _format(double? value) {
    if (value == null) return _k.displayUnavailable.tr();
    return _type == BandMetricType.temperature
        ? value.toStringAsFixed(1)
        : value.round().toString();
  }

  String _formatPair(double? primary, double? secondary) {
    if (_type != BandMetricType.bloodPressure) return _format(primary);
    if (primary == null || secondary == null) {
      return _k.displayUnavailable.tr();
    }
    return '${primary.round()}/${secondary.round()}';
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = dayState.snapshot;
    final historyMeasurement = !dayState.isToday && onHistoryAnalyze != null
        ? _latestHistoryMeasurement(snapshot)
        : null;
    if (dayState.isLoading && snapshot == null) {
      return const BandDetailLoading();
    }
    if (dayState.status == ActionStatus.isFailure && snapshot == null) {
      return BandDetailErrorState(
        message: dayState.errorMessage,
        onRetry: onRetry,
      );
    }
    if (!dayState.isToday && snapshot?.hasData != true) {
      return BandDetailEmptyState(
        title: _k.detailUiNoDataTitle.tr(),
        description: _k.detailUiNoDataDescription.tr(),
        icon: spec.icon,
        color: bandDetailAccent,
      );
    }

    final historicalStats = snapshot?.statistics;
    final latest = dayState.isToday
        ? metricState.latest
        : historicalStats?.latest;
    final secondaryLatest = dayState.isToday
        ? metricState.latestDiastolic?.toDouble()
        : historicalStats?.secondaryLatest;
    final average = dayState.isToday
        ? metricState.avg
        : historicalStats?.average;
    final secondaryAverage = dayState.isToday
        ? metricState.secondaryAvg
        : historicalStats?.secondaryAverage;
    final minimum = dayState.isToday
        ? metricState.min
        : historicalStats?.minimum;
    final maximum = dayState.isToday
        ? metricState.max
        : historicalStats?.maximum;
    final historicalChartRecords =
        snapshot?.records
            .where((record) => record.primaryValue != null)
            .toList() ??
        const <BandRecord>[];
    final samples = dayState.isToday
        ? metricState.chartSamples
        : historicalChartRecords.map((record) => record.primaryValue!).toList();
    final sampleTimes = dayState.isToday
        ? metricState.chartSampleTimes
        : historicalChartRecords.map((record) => record.measuredAt).toList();
    final secondarySamples = dayState.isToday
        ? metricState.chartSecondarySamples
        : historicalChartRecords
              .map((record) => record.diastolic?.toDouble())
              .whereType<double>()
              .toList();
    final count = dayState.isToday
        ? metricState.samples.length
        : historicalStats?.count ?? 0;
    final latestText =
        latest == null && initialValueText != null && dayState.isToday
        ? initialValueText!
        : _formatPair(latest, secondaryLatest);
    final averageText = _formatPair(average, secondaryAverage);
    final status = _type == BandMetricType.bloodPressure
        ? bloodPressureStatus(latest?.round(), secondaryLatest?.round())
        : metricStatus(_type, latest);
    final trendAverage = snapshot?.trend.isEmpty ?? true
        ? null
        : snapshot!.trend.map((point) => point.value).reduce((a, b) => a + b) /
              snapshot.trend.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        BandDetailSummaryPair(
          first: BandDetailSummaryCard(
            icon: spec.icon,
            title: _k.detailUiLatest.tr(),
            value: latestText,
            unit: _unit,
            color: bandDetailAccent,
            metricIconColor: spec.detailSummaryIconColor,
            subtitle: status?.label,
          ),
          second: BandDetailSummaryCard(
            icon: Icons.analytics_outlined,
            title: _k.detailAverage.tr(),
            value: averageText,
            unit: _unit,
            color: bandDetailAccent,
            metricIconColor: spec.detailSummaryIconColor,
            subtitle: _k.detailUiReadingsCount.tr(
              namedArgs: <String, String>{'count': '$count'},
            ),
          ),
        ),
        // The in-flight state now lives on the full-screen BandMeasuringScreen
        // (vital_detail_page swaps this content out while measuring), so only
        // the time of the last reading remains here.
        if (dayState.isToday && metricState.lastMeasuredAt != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            _k.lastMeasurement.tr(
              namedArgs: <String, String>{
                'time': DateFormat('HH:mm').format(metricState.lastMeasuredAt!),
              },
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
        ],
        const SizedBox(height: 14),
        BandDetailSectionCard(
          title: _k.detailUiDailyOverview.tr(),
          child: Column(
            children: <Widget>[
              if (status != null) ...<Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: MetricStatusChip(status: status),
                ),
                const SizedBox(height: 12),
              ],
              if (_type == BandMetricType.bloodPressure && samples.isNotEmpty)
                BandBloodPressureChart(
                  systolic: samples,
                  diastolic: secondarySamples,
                  sampleTimes: sampleTimes,
                  systolicLabel: _k.detailUiSystolic.tr(),
                  diastolicLabel: _k.detailUiDiastolic.tr(),
                )
              else
                MetricLineChart(
                  samples: samples,
                  sampleTimes: sampleTimes,
                  color: spec.color,
                  height: 170,
                  isMeasuring: dayState.isToday && metricState.isMeasuring,
                  minLabel: minimum == null ? null : _format(minimum),
                  maxLabel: maximum == null ? null : _format(maximum),
                  unit: spec.unit.isEmpty ? null : spec.unit.tr(),
                ),
              const SizedBox(height: 16),
              BandDetailStatsRow(
                items: <BandDetailStatItem>[
                  BandDetailStatItem(
                    label: _k.detailMin.tr(),
                    value: _format(minimum),
                  ),
                  BandDetailStatItem(
                    label: _k.detailAverage.tr(),
                    value: _format(average),
                  ),
                  BandDetailStatItem(
                    label: _k.detailMax.tr(),
                    value: _format(maximum),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (historyMeasurement != null) ...<Widget>[
          const SizedBox(height: 14),
          BandDetailSectionCard(
            title: _k.fitnessAiTitle.tr(),
            icon: Icons.auto_awesome_rounded,
            child: BandHistoryAnalysisAction(
              measurement: historyMeasurement.measurement,
              state: analysisState,
              title: DateFormat(
                'HH:mm',
              ).format(historyMeasurement.record.measuredAt),
              value: _historyValue(historyMeasurement.record),
              onAnalyze: () =>
                  onHistoryAnalyze!(historyMeasurement.measurement),
              onRetry: onAnalysisRetry ?? () {},
            ),
          ),
        ],
        if (dayState.isToday) ...<Widget>[
          const SizedBox(height: 14),
          WButton(
            // Start-only: while a reading is in flight this whole content is
            // swapped for BandMeasuringScreen, which owns the black Stop. The
            // fill is the app primary: light metric tints (e.g.
            // bandTemperature 0xFFF2A0A0) read as a DISABLED button on a
            // full-width fill.
            onTap: () {
              trackAnalyticsClick(
                elementId: AnalyticsElementId.open(
                  'btn_sino_band_measure_start',
                ),
                featureKey: AnalyticsFeatureKey.band,
              );
              onMeasure();
            },
            text: metricState.measurementStatus == ActionStatus.isSuccess
                ? _k.remeasure.tr()
                : _k.ecgPageStart.tr(),
            isDisabled: !isConnected,
          ),
          if (!isConnected) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _k.detail2ConnectPrompt.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
          ],
          if (metricState.errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              metricState.errorMessage!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySRegular(context).copyWith(color: red),
            ),
          ],
          if (analysisState.status != ActionStatus.pure) ...<Widget>[
            const SizedBox(height: 14),
            BandFitnessAnalysisCard(
              state: analysisState,
              onRetry: onAnalysisRetry ?? () {},
              onRepeatMeasurement: onMeasure,
            ),
          ],
        ],
        const SizedBox(height: 14),
        BandDetailTrendCard(
          title: _k.detailUiWeeklyTrend.tr(),
          averageLabel: _k.detailUiWeeklyAverage.tr(),
          averageValue: _format(trendAverage),
          unit: _unit,
          points: snapshot?.trend ?? const [],
          color: bandDetailAccent,
          chartColor: spec.color,
          noDataText: _k.historyNoData.tr(),
        ),
      ],
    );
  }

  _VitalHistoryMeasurement? _latestHistoryMeasurement(
    BandDetailSnapshot? snapshot,
  ) {
    if (snapshot == null) return null;
    final recordType = BandRecord.typeOf(_type);
    _VitalHistoryMeasurement? latest;
    for (final record in snapshot.records) {
      if (record.type != recordType) continue;
      final measurement = BandFitnessMeasurement.tryFromHistoricalRecord(
        record,
      );
      if (measurement == null) continue;
      if (latest == null ||
          record.measuredAt.isAfter(latest.record.measuredAt)) {
        latest = _VitalHistoryMeasurement(
          record: record,
          measurement: measurement,
        );
      }
    }
    return latest;
  }

  String _historyValue(BandRecord record) => _formatPair(
    record.systolic?.toDouble() ?? record.value?.toDouble(),
    record.diastolic?.toDouble(),
  );
}

class _VitalHistoryMeasurement {
  const _VitalHistoryMeasurement({
    required this.record,
    required this.measurement,
  });

  final BandRecord record;
  final BandFitnessMeasurement measurement;
}
