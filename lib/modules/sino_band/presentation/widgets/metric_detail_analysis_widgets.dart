part of '../pages/metric_detail_page.dart';

class _UpcomingBody extends StatelessWidget {
  const _UpcomingBody({required this.spec, this.valueText, this.valueInfo});
  final SinoMetricSpec spec;

  /// When set, this metric has a derived value (e.g. MET) — show it instead of
  /// the "coming soon" placeholder.
  final String? valueText;
  final String? valueInfo;

  @override
  Widget build(BuildContext context) {
    final hasValue = valueText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          child: Column(
            children: [
              const SizedBox(height: 8),
              // MET and other derived/upcoming metrics are not live native
              // measurements, so their icon must not imitate a second loader.
              MetricIcon(spec: spec, size: 64),
              const SizedBox(height: 12),
              if (hasValue) ...[
                Text(
                  valueText!,
                  style: AppTextStyles.displayLBold(context).copyWith(
                    color: spec.color,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                spec.subtitle.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
              const SizedBox(height: 8),
              Text(
                hasValue
                    ? (valueInfo ?? '').tr()
                    : AppLocaleKeys.sino_band.detailUpcoming.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.descriptionLRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _AiAnalysisCard(spec: spec),
      ],
    );
  }
}

class _AiAnalysisCard extends StatelessWidget {
  const _AiAnalysisCard({required this.spec});
  final SinoMetricSpec spec;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      bandCritical,
                      bandYellow,
                      bandHealthy,
                      bandBlue,
                      bandSleepDeep,
                      bandCritical,
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppLocaleKeys.sino_band.detailAiTitle.tr(),
                style: AppTextStyles.bodyMRegular(
                  context,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  AppLocaleKeys.sino_band.detailAiSub.tr(),
                  style: AppTextStyles.descriptionLRegular(
                    context,
                  ).copyWith(color: stormGrey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            AppLocaleKeys.sino_band.detailAiBody.tr(),
            style: AppTextStyles.bodySRegular(
              context,
            ).copyWith(color: stormGrey),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: bandCardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: serviceTileBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTextStyles.headingMMedium(
                context,
              ).copyWith(color: color, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.descriptionMRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
          ],
        ),
      ),
    );
  }
}
