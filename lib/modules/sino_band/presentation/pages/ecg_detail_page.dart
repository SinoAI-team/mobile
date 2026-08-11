import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/assets/constants/storage_keys.dart';
import 'package:sinoai/core/di/di_settings.dart';
import 'package:sinoai/core/routing/app_routes.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/core/services/storage.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/date_picker/date_picker_helper.dart';
import 'package:sinoai/globals/widgets/keep_screen_awake.dart';
import 'package:sinoai/modules/sino_band/domain/repo/sino_band_repository.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/data/model/band_fitness_analysis_mapper.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_record.dart';
import 'package:sinoai/modules/sino_band/domain/usecase/load_band_detail_usecase.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/connection/sino_band_connection_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/ecg/ecg_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/ecg/ecg_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/ecg/ecg_state.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_event.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/ecg_instructions_sheet.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/band_detail_share.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_shell.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_fitness_analysis_card.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/ecg_measurement_button.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/ecg_wave_card.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;
const _ecgDetailColor = bandEcg;

/// ECG measurement page: live waveform streamed from the band's dedicated
/// high-rate channel, start/stop controls, and the final HR/HRV verdict.
class EcgDetailPage extends StatelessWidget {
  const EcgDetailPage({super.key});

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

  /// A reading just completed: refresh today's history list and push the new
  /// pulse onto the dashboard ECG tile (which mirrors the last saved reading).
  void _onEcgMeasured(BuildContext context) {
    context.read<BandDetailDayBloc>().add(const BandDetailDayEvent.refreshed());
    unawaited(context.read<SinoBandConnectionBloc>().reloadEcg());
  }

  void _onEcgDiagnosis(BuildContext context, EcgState state) {
    final diagnosis = state.diagnosis;
    final measuredAt = state.measuredAt;
    if (diagnosis == null || measuredAt == null || diagnosis.hr == null) {
      return;
    }
    final measurement = BandFitnessMeasurement.ecg(
      measuredAt: measuredAt,
      classification: BandFitnessAnalysisMapper.ecgClassificationFromVendor(
        diagnosis.result,
      ),
      averageHeartRate: diagnosis.hr,
      durationSeconds: diagnosis.durationSeconds,
      samplingFrequencyHz: state.waveformRateHz,
      vendorCode: diagnosis.result,
    );
    _requestAnalysis(context, measurement);
  }

  void _requestAnalysis(
    BuildContext context,
    BandFitnessMeasurement measurement,
  ) {
    final bloc = context.read<BandFitnessAnalysisBloc>();
    if (bloc.state.measurementKey == measurement.identityKey &&
        bloc.state.status != ActionStatus.pure) {
      return;
    }
    bloc.add(BandFitnessAnalysisEvent.analyze(measurement));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<EcgBloc>(
          create: (_) => EcgBloc(
            serviceLocator<SinoBandRepository>(),
            serviceLocator<SinoBandConnectionBloc>(),
          ),
        ),
        BlocProvider<SinoBandConnectionBloc>.value(
          value: serviceLocator<SinoBandConnectionBloc>(),
        ),
        BlocProvider<BandDetailDayBloc>(
          create: (_) => BandDetailDayBloc(
            loadDetail: serviceLocator<LoadBandDetailUseCase>(),
            kind: BandDetailKind.ecg,
          ),
        ),
        BlocProvider<BandFitnessAnalysisBloc>(
          create: (_) => serviceLocator<BandFitnessAnalysisBloc>(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<EcgBloc, EcgState>(
            listenWhen: (previous, current) =>
                previous.isMeasuring &&
                current.measurementStatus == ActionStatus.isSuccess,
            listener: (context, _) => _onEcgMeasured(context),
          ),
          // Confirm a completed reading with a subtle tap.
          BlocListener<EcgBloc, EcgState>(
            listenWhen: (previous, current) =>
                previous.diagnosis == null && current.diagnosis != null,
            listener: (context, _) => HapticFeedback.mediumImpact(),
          ),
          BlocListener<EcgBloc, EcgState>(
            listenWhen: (previous, current) =>
                previous.diagnosis == null && current.diagnosis != null,
            listener: _onEcgDiagnosis,
          ),
          BlocListener<BandDetailDayBloc, BandDetailDayState>(
            listenWhen: (previous, current) =>
                previous.selectedDate != current.selectedDate,
            listener: (context, state) {
              context.read<BandFitnessAnalysisBloc>().add(
                const BandFitnessAnalysisEvent.clear(),
              );
              if (!state.isToday && context.read<EcgBloc>().state.isMeasuring) {
                context.read<EcgBloc>().add(const EcgBlocEvent.stop());
              }
            },
          ),
        ],
        child: BlocBuilder<BandDetailDayBloc, BandDetailDayState>(
          builder: (context, dayState) => BandDetailPageShell(
            title: _k.metricsEcg.tr(),
            selectedDate: dayState.selectedDate,
            previousDayLabel: _k.detailUiPreviousDay.tr(),
            nextDayLabel: _k.detailUiNextDay.tr(),
            calendarLabel: _k.detailUiChooseDate.tr(),
            shareLabel: _k.detailUiShare.tr(),
            onShare: dayState.snapshot?.hasData == true
                ? () => unawaited(
                    BandDetailShare.share(
                      context: context,
                      metric: _k.metricsEcg.tr(),
                      unit: _k.displayUnitBpm.tr(),
                      snapshot: dayState.snapshot!,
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
              builder: (context, connection) => BlocBuilder<EcgBloc, EcgState>(
                builder: (context, ecgState) =>
                    BlocBuilder<
                      BandFitnessAnalysisBloc,
                      BandFitnessAnalysisState
                    >(
                      builder: (context, analysisState) => KeepScreenAwake(
                        active: ecgState.isMeasuring,
                        child: _EcgContent(
                          dayState: dayState,
                          state: ecgState,
                          analysisState: analysisState,
                          isConnected: connection.isReady,
                        ),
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

class _EcgContent extends StatelessWidget {
  const _EcgContent({
    required this.dayState,
    required this.state,
    required this.analysisState,
    required this.isConnected,
  });

  final BandDetailDayState dayState;
  final EcgState state;
  final BandFitnessAnalysisState analysisState;
  final bool isConnected;

  /// Starts a measurement, showing the pre-ECG guidance first unless the user
  /// opted out of it.
  Future<void> _onStartTap(BuildContext context) async {
    trackAnalyticsClick(
      elementId: AnalyticsElementId.open('btn_sino_band_measure_start'),
      featureKey: AnalyticsFeatureKey.band,
      position: 'ecg',
    );
    context.read<BandFitnessAnalysisBloc>().add(
      const BandFitnessAnalysisEvent.clear(),
    );
    if (StorageRepository.getBool(StorageKeys.bandEcgInstructionsHidden)) {
      context.read<EcgBloc>().add(const EcgBlocEvent.start());
      return;
    }
    await _startAfterInstructions(context);
  }

  /// Opens the guidance sheet and starts only if the user proceeds from it.
  Future<void> _startAfterInstructions(BuildContext context) async {
    final bloc = context.read<EcgBloc>();
    final proceed = await showEcgInstructionsSheet(context);
    if (proceed && context.mounted) bloc.add(const EcgBlocEvent.start());
  }

  @override
  Widget build(BuildContext context) {
    final records = dayState.snapshot?.records ?? const [];
    if (!dayState.isToday && dayState.isLoading && dayState.snapshot == null) {
      return const BandDetailLoading();
    }
    if (!dayState.isToday && records.isEmpty) {
      return BandDetailEmptyState(
        title: _k.detailUiNoDataTitle.tr(),
        description: _k.detailUiNoDataDescription.tr(),
        color: _ecgDetailColor,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        if (dayState.isToday) ...<Widget>[
          EcgWaveCard(state: state),
          if (state.diagnosis != null) ...<Widget>[
            const SizedBox(height: 12),
            // Fade + gentle scale as the verdict appears.
            TweenAnimationBuilder<double>(
              key: ValueKey(state.measuredAt),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
              ),
              child: _ResultCard(state: state),
            ),
          ],
          const SizedBox(height: 12),
          // ECG is a LIVE-result surface (the waveform is visible while
          // measuring), so it gets no full-screen measuring page — instead the
          // action button follows the uniform pair: Start = primary, and an
          // in-place black Stop while a reading runs (progress lives in the
          // wave card above).
          EcgMeasurementButton(
            isMeasuring: state.isMeasuring,
            hasDiagnosis: state.diagnosis != null,
            isConnected: isConnected,
            onStart: () => _onStartTap(context),
            onStop: () {
              trackAnalyticsClick(
                elementId: AnalyticsElementId.open(
                  'btn_sino_band_measure_stop',
                ),
                featureKey: AnalyticsFeatureKey.band,
                position: 'ecg',
              );
              context.read<EcgBloc>().add(const EcgBlocEvent.stop());
            },
          ),
          if (analysisState.status != ActionStatus.pure) ...<Widget>[
            const SizedBox(height: 14),
            BandFitnessAnalysisCard(
              state: analysisState,
              onRetry: () => context.read<BandFitnessAnalysisBloc>().add(
                const BandFitnessAnalysisEvent.retry(),
              ),
              onRepeatMeasurement: () => unawaited(_onStartTap(context)),
            ),
          ],
          if (!state.isMeasuring) ...<Widget>[
            const SizedBox(height: 10),
            Center(
              child: InkWell(
                onTap: () {
                  trackAnalyticsClick(
                    elementId: AnalyticsElementId.open(
                      'link_sino_band_measure_info',
                    ),
                    featureKey: AnalyticsFeatureKey.band,
                    position: 'ecg',
                  );
                  _startAfterInstructions(context);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.info_outline,
                        size: 16,
                        color: stormGrey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _k.infoMeasure.tr(),
                        style: AppTextStyles.bodySRegular(
                          context,
                        ).copyWith(color: stormGrey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (!isConnected) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _k.detail2ConnectPrompt.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
          ],
          if (state.errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              state.errorMessage!,
              textAlign: TextAlign.center,
              style: AppTextStyles.descriptionLRegular(
                context,
              ).copyWith(color: red),
            ),
          ],
        ],
        if (records.isNotEmpty) ...<Widget>[
          if (dayState.isToday) const SizedBox(height: 14),
          _EcgHistoryCard(records: records),
        ],
      ],
    );
  }
}

class _EcgHistoryCard extends StatelessWidget {
  const _EcgHistoryCard({required this.records});

  final List<BandRecord> records;

  @override
  Widget build(BuildContext context) => BandDetailSectionCard(
    title: _k.ecgDailyHistory.tr(),
    child: Column(
      children: <Widget>[
        for (final record in records.reversed) ...<Widget>[
          _EcgHistoryRow(record: record),
          if (record != records.first) const Divider(height: 1),
        ],
      ],
    ),
  );
}

/// One daily-history entry. When the reading carries a stored waveform, the row
/// becomes tappable and opens the recorded trace; otherwise it is display-only.
class _EcgHistoryRow extends StatelessWidget {
  const _EcgHistoryRow({required this.record});

  final BandRecord record;

  @override
  Widget build(BuildContext context) {
    final hasWaveform = record.samples?.isNotEmpty ?? false;
    final hasAnalysisMeasurement =
        BandFitnessMeasurement.tryFromHistoricalRecord(record) != null;
    final canOpenHistory = hasWaveform || hasAnalysisMeasurement;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: canOpenHistory
          ? () {
              trackAnalyticsClick(
                elementId: AnalyticsElementId.open('row_sino_band_ecg_history'),
                featureKey: AnalyticsFeatureKey.band,
              );
              context.pushNamed(RouteName.sinoBandEcgHistory, extra: record);
            }
          : null,
      leading: const CircleAvatar(
        backgroundColor: serviceTileBg,
        child: Icon(Icons.monitor_heart_outlined, color: _ecgDetailColor),
      ),
      title: Text(
        '${record.value?.round() ?? '--'} ${_k.displayUnitBpm.tr()}',
        style: AppTextStyles.bodyMSemiBold(context),
      ),
      subtitle: Text(
        '${_k.displayLabelHrv.tr()}: ${record.hrv ?? '--'} ${_k.displayUnitMillisecond.tr()}',
        style: AppTextStyles.descriptionLRegular(
          context,
        ).copyWith(color: stormGrey),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            DateFormat('HH:mm').format(record.measuredAt),
            style: AppTextStyles.descriptionLRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
          if (canOpenHistory) ...<Widget>[
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: dividerGrey),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.state});
  final EcgState state;

  @override
  Widget build(BuildContext context) {
    final d = state.diagnosis!;
    // The band reports HR/HRV but no clinical normal/abnormal classification
    // (native sends an empty verdict). Show a NEUTRAL "measured" state — never a
    // fabricated "Normal", which would be a false health assurance.
    final verdict = (d.result ?? '').trim().toLowerCase();
    final isNormal = verdict == 'normal';
    final isAbnormal = verdict.isNotEmpty && !isNormal;
    final (IconData icon, Color color, String label) = isNormal
        ? (Icons.check_rounded, green, _k.ecgPageNormal.tr())
        : isAbnormal
        ? (Icons.priority_high_rounded, red, d.result!)
        : (Icons.monitor_heart_outlined, _ecgDetailColor, _k.ecgMeasured.tr());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: serviceTileBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _k.displayEcgResult.tr(namedArgs: {'result': label}),
                  style: AppTextStyles.bodyLRegular(
                    context,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (state.measuredAt != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  DateFormat('HH:mm').format(state.measuredAt!),
                  style: AppTextStyles.descriptionLRegular(
                    context,
                  ).copyWith(color: stormGrey),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(
                label: _k.ecgPagePulse.tr(),
                value: d.hr?.toString() ?? _k.displayUnavailable.tr(),
                unit: _k.displayUnitBpm.tr(),
              ),
              _Stat(
                label: _k.displayLabelHrv.tr(),
                value: d.hrv?.toString() ?? _k.displayUnavailable.tr(),
                unit: _k.displayUnitMillisecond.tr(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _k.ecgDisclaimer.tr(),
            style: AppTextStyles.descriptionMRegular(
              context,
            ).copyWith(color: stormGrey, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.unit});
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.descriptionLRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTextStyles.headingLMedium(
                  context,
                ).copyWith(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: AppTextStyles.descriptionLRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
