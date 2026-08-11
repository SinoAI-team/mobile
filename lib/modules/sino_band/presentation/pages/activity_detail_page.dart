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
import 'package:sinoai/modules/sino_band/domain/usecase/load_band_detail_usecase.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/dialog/band_detail_share.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_activity_detail_content.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_shell.dart';

const _k = AppLocaleKeys.sino_band;

enum ActivityKind {
  steps,
  calories,
  distance;

  Color get visualizationColor => switch (this) {
    ActivityKind.steps => bandSteps,
    ActivityKind.calories => bandKcal,
    ActivityKind.distance => bandDistance,
  };
}

class _ActivitySpec {
  const _ActivitySpec({
    required this.detailKind,
    required this.title,
    required this.unit,
    required this.goal,
    required this.visualizationColor,
    required this.icon,
  });

  final BandDetailKind detailKind;
  final String title;
  final String unit;
  final num goal;
  final Color visualizationColor;
  final IconData icon;
}

_ActivitySpec _specOf(ActivityKind kind) => switch (kind) {
  ActivityKind.steps => _ActivitySpec(
    detailKind: BandDetailKind.steps,
    title: AppLocaleKeys.sino_band.steps,
    unit: AppLocaleKeys.sino_band.stepsUnit,
    goal: 10000,
    visualizationColor: kind.visualizationColor,
    icon: Icons.directions_walk,
  ),
  ActivityKind.calories => _ActivitySpec(
    detailKind: BandDetailKind.calories,
    title: AppLocaleKeys.sino_band.calories,
    unit: AppLocaleKeys.sino_band.displayUnitKcal,
    goal: 800,
    visualizationColor: kind.visualizationColor,
    icon: Icons.local_fire_department,
  ),
  ActivityKind.distance => _ActivitySpec(
    detailKind: BandDetailKind.distance,
    title: AppLocaleKeys.sino_band.distance,
    unit: AppLocaleKeys.sino_band.displayUnitMeter,
    goal: 7000,
    visualizationColor: kind.visualizationColor,
    icon: Icons.route,
  ),
};

class ActivityDetailPage extends StatelessWidget {
  const ActivityDetailPage({super.key, required this.kind});

  final ActivityKind kind;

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
    final spec = _specOf(kind);
    return BlocProvider<BandDetailDayBloc>(
      create: (_) => BandDetailDayBloc(
        loadDetail: serviceLocator<LoadBandDetailUseCase>(),
        kind: spec.detailKind,
      ),
      child: BlocBuilder<BandDetailDayBloc, BandDetailDayState>(
        builder: (context, state) {
          return BandDetailPageShell(
            title: spec.title.tr(),
            selectedDate: state.selectedDate,
            previousDayLabel: _k.detailUiPreviousDay.tr(),
            nextDayLabel: _k.detailUiNextDay.tr(),
            calendarLabel: _k.detailUiChooseDate.tr(),
            shareLabel: _k.detailUiShare.tr(),
            onShare: state.snapshot?.hasData == true
                ? () => unawaited(
                    BandDetailShare.share(
                      context: context,
                      metric: spec.title.tr(),
                      unit: spec.unit.tr(),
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
            child: BandActivityDetailContent(
              title: spec.title.tr(),
              unit: spec.unit.tr(),
              goal: spec.goal,
              visualizationColor: spec.visualizationColor,
              icon: spec.icon,
              state: state,
              onRetry: () => context.read<BandDetailDayBloc>().add(
                const BandDetailDayEvent.refreshed(),
              ),
            ),
          );
        },
      ),
    );
  }
}
