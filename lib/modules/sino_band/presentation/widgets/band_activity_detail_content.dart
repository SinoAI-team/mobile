import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/detail_day/band_detail_day_bloc.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;

class BandActivityDetailContent extends StatelessWidget {
  const BandActivityDetailContent({
    super.key,
    required this.title,
    required this.unit,
    required this.goal,
    required this.visualizationColor,
    required this.icon,
    required this.state,
    required this.onRetry,
  });

  final String title;
  final String unit;
  final num goal;
  final Color visualizationColor;
  final IconData icon;
  final BandDetailDayState state;
  final VoidCallback onRetry;

  String _format(num? value) =>
      value == null ? _k.displayUnavailable.tr() : value.round().toString();

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    if (state.isLoading && snapshot == null) {
      return const BandDetailLoading();
    }
    if (state.status == ActionStatus.isFailure && snapshot == null) {
      return BandDetailErrorState(
        message: state.errorMessage,
        onRetry: onRetry,
      );
    }
    if (snapshot?.hasData != true) {
      return BandDetailEmptyState(
        title: _k.detailUiNoDataTitle.tr(),
        description: _k.detailUiActivityNoDataDescription.tr(),
        icon: icon,
        color: bandDetailAccent,
      );
    }

    final value = snapshot?.statistics?.latest;
    final progress = value == null ? 0.0 : (value / goal).clamp(0.0, 1.0);
    final trend = snapshot?.trend ?? const [];
    final trendAverage = trend.isEmpty
        ? null
        : trend.map((point) => point.value).reduce((a, b) => a + b) /
              trend.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        BandDetailSummaryPair(
          first: BandDetailSummaryCard(
            icon: icon,
            title: _k.detailUiSelectedDay.tr(),
            value: _format(value),
            unit: unit,
            color: bandDetailAccent,
            metricIconColor: bandDetailAccent,
            subtitle: title,
          ),
          second: BandDetailSummaryCard(
            icon: Icons.flag_outlined,
            title: _k.detailUiDailyGoal.tr(),
            value: _format(goal),
            unit: unit,
            color: bandDetailAccent,
            metricIconColor: bandDetailAccent,
            subtitle: _k.detailUiCompleted.tr(),
          ),
        ),
        const SizedBox(height: 14),
        BandDetailSectionCard(
          title: _k.detailUiDailyOverview.tr(),
          child: Column(
            children: <Widget>[
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    SizedBox.expand(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, animated, _) => CircularProgressIndicator(
                          value: animated,
                          strokeWidth: 15,
                          strokeCap: StrokeCap.round,
                          backgroundColor: visualizationColor.withValues(
                            alpha: 0.12,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            visualizationColor,
                          ),
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(icon, color: bandDetailAccent, size: 30),
                        const SizedBox(height: 8),
                        Text(
                          _format(value),
                          style: AppTextStyles.displayLBold(
                            context,
                          ).copyWith(color: bandDetailAccent),
                        ),
                        Text(
                          unit,
                          style: AppTextStyles.bodyMRegular(
                            context,
                          ).copyWith(color: stormGrey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _k.displayActivityProgress.tr(
                  namedArgs: <String, String>{
                    'value': _format(value),
                    'goal': _format(goal),
                    'unit': unit,
                    'progress': '${(progress * 100).round()}',
                  },
                ),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        BandDetailTrendCard(
          title: _k.detailUiWeeklyTrend.tr(),
          averageLabel: _k.detailUiWeeklyAverage.tr(),
          averageValue: _format(trendAverage),
          unit: unit,
          points: trend,
          color: visualizationColor,
          noDataText: _k.historyNoData.tr(),
        ),
      ],
    );
  }
}
