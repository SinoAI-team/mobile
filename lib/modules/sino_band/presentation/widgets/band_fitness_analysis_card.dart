import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/globals/widgets/interactions/w_button.dart';
import 'package:sinoai/globals/widgets/progress_bar/app_circle_progress_bar.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_fitness_analysis.dart';
import 'package:sinoai/modules/sino_band/presentation/bloc/fitness_analysis/band_fitness_analysis_state.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_components.dart';
import 'package:sinoai/utils/action_status.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;

class BandFitnessAnalysisCard extends StatelessWidget {
  const BandFitnessAnalysisCard({
    super.key,
    required this.state,
    required this.onRetry,
    this.onRepeatMeasurement,
  });

  final BandFitnessAnalysisState state;
  final VoidCallback onRetry;
  final VoidCallback? onRepeatMeasurement;

  @override
  Widget build(BuildContext context) {
    if (state.status == ActionStatus.pure) return const SizedBox.shrink();
    final analysis = state.analysis;
    final color = analysis == null ? primaryColor : _statusColor(analysis);
    return BandDetailSectionCard(
      title: _k.fitnessAiTitle.tr(),
      icon: Icons.auto_awesome_rounded,
      color: color,
      trailing: analysis == null
          ? null
          : _StatusBadge(
              label: _urgencyLabel(analysis.urgency).tr(),
              color: color,
            ),
      child: switch (state.status) {
        ActionStatus.isLoading => const _AnalysisLoading(),
        ActionStatus.isFailure => _AnalysisFailure(
          onRetry: state.canRetry ? onRetry : null,
        ),
        ActionStatus.isSuccess when analysis != null => _AnalysisResult(
          analysis: analysis,
          color: color,
          onRepeatMeasurement: onRepeatMeasurement,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  static Color _statusColor(BandFitnessAnalysis analysis) {
    switch (analysis.urgency) {
      case BandFitnessUrgency.emergency:
      case BandFitnessUrgency.urgent:
        return bandCritical;
      case BandFitnessUrgency.contactClinician:
      case BandFitnessUrgency.repeat:
        return bandWarning;
      case BandFitnessUrgency.none:
      case BandFitnessUrgency.unknown:
        break;
    }
    return switch (analysis.severity.trim().toLowerCase()) {
      'critical' || 'high' || 'severe' => bandCritical,
      'medium' || 'moderate' || 'warning' => bandWarning,
      'invalid' => bandWarning,
      _ => bandHealthy,
    };
  }

  static String _urgencyLabel(BandFitnessUrgency urgency) => switch (urgency) {
    BandFitnessUrgency.none => _k.fitnessAiStatusNone,
    BandFitnessUrgency.repeat => _k.fitnessAiStatusRepeat,
    BandFitnessUrgency.contactClinician => _k.fitnessAiStatusContact,
    BandFitnessUrgency.urgent => _k.fitnessAiStatusUrgent,
    BandFitnessUrgency.emergency => _k.fitnessAiStatusEmergency,
    BandFitnessUrgency.unknown => _k.fitnessAiStatusUnknown,
  };
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: AppTextStyles.bodySSemiBold(context).copyWith(color: color),
    ),
  );
}

class _AnalysisLoading extends StatelessWidget {
  const _AnalysisLoading();

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      const WCircleProgressBar(size: 24),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          _k.fitnessAiAnalyzing.tr(),
          style: AppTextStyles.bodyMRegular(context).copyWith(color: stormGrey),
        ),
      ),
    ],
  );
}

class _AnalysisFailure extends StatelessWidget {
  const _AnalysisFailure({required this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(
        _k.fitnessAiErrorTitle.tr(),
        style: AppTextStyles.bodyLSemiBold(context),
      ),
      const SizedBox(height: 6),
      Text(
        _k.fitnessAiErrorMessage.tr(),
        style: AppTextStyles.bodyMRegular(context).copyWith(color: stormGrey),
      ),
      if (onRetry != null) ...<Widget>[
        const SizedBox(height: 14),
        WButton(
          onTap: () {
            trackAnalyticsClick(
              elementId: AnalyticsElementId.open(
                'btn_sino_band_analysis_retry',
              ),
              featureKey: AnalyticsFeatureKey.band,
            );
            onRetry!();
          },
          text: _k.fitnessAiRetry.tr(),
          height: 44,
        ),
      ],
    ],
  );
}

class _AnalysisResult extends StatelessWidget {
  const _AnalysisResult({
    required this.analysis,
    required this.color,
    required this.onRepeatMeasurement,
  });

  final BandFitnessAnalysis analysis;
  final Color color;
  final VoidCallback? onRepeatMeasurement;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(
        analysis.title,
        style: AppTextStyles.headingSSemiBold(context).copyWith(color: color),
      ),
      const SizedBox(height: 8),
      Text(analysis.message, style: AppTextStyles.bodyMRegular(context)),
      if (analysis.recommendations.isNotEmpty) ...<Widget>[
        const SizedBox(height: 16),
        Text(
          _k.fitnessAiRecommendations.tr(),
          style: AppTextStyles.bodyMSemiBold(context),
        ),
        const SizedBox(height: 8),
        for (final recommendation in analysis.recommendations)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 6, color: color),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    recommendation,
                    style: AppTextStyles.bodyMRegular(context),
                  ),
                ),
              ],
            ),
          ),
      ],
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: solitude,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.info_outline_rounded, size: 18, color: stormGrey),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                analysis.disclaimer,
                style: AppTextStyles.bodySRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
            ),
          ],
        ),
      ),
      if (analysis.requiresRepeat && onRepeatMeasurement != null) ...<Widget>[
        const SizedBox(height: 14),
        WButton(
          onTap: () {
            trackAnalyticsClick(
              elementId: AnalyticsElementId.open(
                'btn_sino_band_measure_repeat',
              ),
              featureKey: AnalyticsFeatureKey.band,
            );
            onRepeatMeasurement!();
          },
          text: _k.fitnessAiMeasureAgain.tr(),
          height: 44,
          color: color,
        ),
      ],
    ],
  );
}
