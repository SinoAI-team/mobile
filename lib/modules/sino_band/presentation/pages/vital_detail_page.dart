import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/date_picker/date_picker_helper.dart';
import 'package:sinoai/globals/widgets/keep_screen_awake.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/domain/repo/sino_band_repository.dart';
import 'package:sinoai/modules/sino_band/domain/usecase/load_band_detail_usecase.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/metric_detail/metric_detail_state.dart';
import 'package:sinoai/modules/sino_band/presentation/mapper/sino_metric_spec.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/band_detail_share.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_shell.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_measuring_screen.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_vital_detail_content.dart';
import 'package:sinoai/utils/action_status.dart';

const _k = AppLocaleKeys.sino_band;

class VitalDetailPage extends StatelessWidget {
  const VitalDetailPage({super.key, required this.spec, this.initialValueText});

  final SinoMetricSpec spec;
  final String? initialValueText;

  BandDetailKind get _kind => switch (spec.liveType!) {
    BandMetricType.heartRate => BandDetailKind.heartRate,
    BandMetricType.bloodPressure => BandDetailKind.bloodPressure,
    BandMetricType.spo2 => BandDetailKind.spo2,
    BandMetricType.temperature => BandDetailKind.temperature,
    BandMetricType.stress => BandDetailKind.stress,
  };

  void _onDateTap(BuildContext context) {
    final bloc = context.read<BandDetailDayBloc>();
    final selectedDate = bloc.state.selectedDate;
    unawaited(
      DatePickerHelper.showPlatformDatePicker(
        context: context,
        initialDateStr: selectedDate.toIso8601String(),
        isPastPicker: true,
        firstDateOverride: DateTime.now().subtract(const Duration(days: 90)),
        lastDateOverride: BandDetailDatePolicy.dateOnly(DateTime.now()),
        title: _k.detailUiChooseDate.tr(),
        onSelect: (_, date) => bloc.add(BandDetailDayEvent.dateSelected(date)),
      ),
    );
  }

  void _onMeasurementCompleted(BuildContext context, MetricDetailState state) {
    context.read<BandDetailDayBloc>().add(const BandDetailDayEvent.refreshed());
    final metric = state.completedMeasurement;
    if (metric == null) return;
    final measurement = BandFitnessMeasurement.tryFromBandMetric(metric);
    if (measurement == null) return;
    _requestAnalysis(context, measurement);
  }

  void _onTodayMetricStateChanged(
    BuildContext context,
    MetricDetailState state, {
    bool force = false,
  }) {
    if (!context.read<BandDetailDayBloc>().state.isToday) return;
    final measurement = _measurementFromMetricState(state);
    if (measurement == null) return;
    _requestAnalysis(context, measurement, force: force);
  }

  void _requestAnalysis(
    BuildContext context,
    BandFitnessMeasurement measurement, {
    bool force = false,
  }) {
    final bloc = context.read<BandFitnessAnalysisBloc>();
    if (!force &&
        bloc.state.measurementKey == measurement.identityKey &&
        bloc.state.status != ActionStatus.pure) {
      return;
    }
    bloc.add(BandFitnessAnalysisEvent.analyze(measurement));
  }

  BandFitnessMeasurement? _measurementFromMetricState(MetricDetailState state) {
    final type = spec.liveType!;
    final metric = BandFitnessMetric.fromBandMetricType(type);
    final measuredAt = state.lastMeasuredAt;
    final latest = state.latest;
    if (metric == null || measuredAt == null || latest == null) return null;
    if (type == BandMetricType.bloodPressure && state.latestDiastolic == null) {
      return null;
    }
    return BandFitnessMeasurement(
      metric: metric,
      measuredAt: measuredAt,
      value: type == BandMetricType.bloodPressure ? null : latest,
      systolic: type == BandMetricType.bloodPressure ? latest.round() : null,
      diastolic: type == BandMetricType.bloodPressure
          ? state.latestDiastolic
          : null,
    );
  }

  void _startMeasurement(BuildContext context) {
    context.read<BandFitnessAnalysisBloc>().add(
      const BandFitnessAnalysisEvent.clear(),
    );
    context.read<MetricDetailBloc>().add(const MetricDetailEvent.remeasure());
  }

  @override
  Widget build(BuildContext context) {
    final repository = serviceLocator<SinoBandRepository>();
    final connection = serviceLocator<SinoBandConnectionBloc>();
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SinoBandConnectionBloc>.value(value: connection),
        BlocProvider<MetricDetailBloc>(
          create: (_) =>
              MetricDetailBloc(repository, connection, spec.liveType!),
        ),
        BlocProvider<BandDetailDayBloc>(
          create: (_) => BandDetailDayBloc(
            loadDetail: serviceLocator<LoadBandDetailUseCase>(),
            kind: _kind,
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
                previous.selectedDate != current.selectedDate,
            listener: (context, state) {
              context.read<MetricDetailBloc>().add(
                MetricDetailEvent.dateModeChanged(isToday: state.isToday),
              );
              context.read<BandFitnessAnalysisBloc>().add(
                const BandFitnessAnalysisEvent.clear(),
              );
              if (state.isToday) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!context.mounted) return;
                  _onTodayMetricStateChanged(
                    context,
                    context.read<MetricDetailBloc>().state,
                    force: true,
                  );
                });
              }
            },
          ),
          BlocListener<MetricDetailBloc, MetricDetailState>(
            listenWhen: (previous, current) =>
                previous.isMeasuring &&
                current.measurementStatus == ActionStatus.isSuccess,
            listener: _onMeasurementCompleted,
          ),
          BlocListener<MetricDetailBloc, MetricDetailState>(
            listenWhen: (previous, current) =>
                current.completedMeasurement == null &&
                (previous.latest != current.latest ||
                    previous.latestDiastolic != current.latestDiastolic ||
                    previous.lastMeasuredAt != current.lastMeasuredAt),
            listener: _onTodayMetricStateChanged,
          ),
        ],
        child: BlocBuilder<BandDetailDayBloc, BandDetailDayState>(
          builder: (context, dayState) {
            return BlocBuilder<MetricDetailBloc, MetricDetailState>(
              builder: (context, metricState) => PopScope(
                // While a one-shot reading is in flight the measuring screen
                // owns the WHOLE display and its black Stop is the only exit —
                // system back / swipe-back is blocked until it finishes.
                canPop: !metricState.isMeasuring,
                child: Stack(
                  children: [
                    BandDetailPageShell(
                      title: spec.title.tr(),
                      selectedDate: dayState.selectedDate,
                      previousDayLabel: _k.detailUiPreviousDay.tr(),
                      nextDayLabel: _k.detailUiNextDay.tr(),
                      calendarLabel: _k.detailUiChooseDate.tr(),
                      shareLabel: _k.detailUiShare.tr(),
                      onShare: dayState.snapshot?.hasData == true
                          ? () => unawaited(
                              BandDetailShare.share(
                                context: context,
                                metric: spec.title.tr(),
                                unit:
                                    spec.liveType ==
                                        BandMetricType.bloodPressure
                                    ? _k.displayUnitMmhg.tr()
                                    : spec.unit.tr(),
                                snapshot: dayState.snapshot!,
                              ),
                            )
                          : null,
                      onPreviousDay: () => context
                          .read<BandDetailDayBloc>()
                          .add(const BandDetailDayEvent.previousDayRequested()),
                      onNextDay: () => context.read<BandDetailDayBloc>().add(
                        const BandDetailDayEvent.nextDayRequested(),
                      ),
                      onDateTap: () => _onDateTap(context),
                      child:
                          BlocBuilder<
                            SinoBandConnectionBloc,
                            SinoBandConnectionState
                          >(
                            builder: (context, connectionState) =>
                                BlocBuilder<
                                  BandFitnessAnalysisBloc,
                                  BandFitnessAnalysisState
                                >(
                                  builder: (context, analysisState) => KeepScreenAwake(
                                    active: metricState.isMeasuring,
                                    child: BandVitalDetailContent(
                                      spec: spec,
                                      dayState: dayState,
                                      metricState: metricState,
                                      analysisState: analysisState,
                                      initialValueText: initialValueText,
                                      isConnected: connectionState.isReady,
                                      onRetry: () =>
                                          context.read<BandDetailDayBloc>().add(
                                            const BandDetailDayEvent.refreshed(),
                                          ),
                                      onAnalysisRetry: () => context
                                          .read<BandFitnessAnalysisBloc>()
                                          .add(
                                            const BandFitnessAnalysisEvent.retry(),
                                          ),
                                      onHistoryAnalyze: (measurement) => context
                                          .read<BandFitnessAnalysisBloc>()
                                          .add(
                                            BandFitnessAnalysisEvent.analyze(
                                              measurement,
                                            ),
                                          ),
                                      onMeasure: () =>
                                          _startMeasurement(context),
                                    ),
                                  ),
                                ),
                          ),
                    ),
                    if (metricState.isMeasuring)
                      Positioned.fill(
                        child: BandMeasuringScreen(
                          spec: spec,
                          duration: context
                              .read<MetricDetailBloc>()
                              .measureTimeout,
                          onStop: () => context.read<MetricDetailBloc>().add(
                            const MetricDetailEvent.stopMeasurement(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
