import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/globals/states/empty_state.dart';
import 'package:sinoai/globals/widgets/app_error_widget.dart';
import 'package:sinoai/globals/widgets/interactions/w_scale.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/globals/widgets/shimmer/app_shimmer.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/band_detail_trend_chart.dart';
import 'package:sinoai/utils/text_styles.dart';

class BandDetailSurface extends StatelessWidget {
  const BandDetailSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: bandCardShadow,
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class BandDetailSummaryPair extends StatelessWidget {
  const BandDetailSummaryPair({
    super.key,
    required this.first,
    required this.second,
  });

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      ),
    );
  }
}

class BandDetailSummaryCard extends StatelessWidget {
  const BandDetailSummaryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.metricIconColor,
    this.unit,
    this.valueWidget,
    this.valueStyle,
    this.subtitle,
    this.onInfoTap,
    this.infoLabel,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final Color? metricIconColor;
  final String? unit;
  final Widget? valueWidget;
  final TextStyle? valueStyle;
  final String? subtitle;
  final VoidCallback? onInfoTap;
  final String? infoLabel;

  @override
  Widget build(BuildContext context) {
    final isMetricAppearance = metricIconColor != null;
    final effectiveIconColor = metricIconColor ?? color;
    final iconWidget = isMetricAppearance
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: effectiveIconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Icon(icon, color: effectiveIconColor, size: 20),
            ),
          )
        : Icon(icon, color: color, size: 22);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            iconWidget,
            SizedBox(width: isMetricAppearance ? 10 : 8),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: isMetricAppearance
                    ? AppTextStyles.bodyLSemiBold(
                        context,
                      ).copyWith(color: textBlack)
                    : AppTextStyles.bodyXlSemiBold(
                        context,
                      ).copyWith(color: color),
              ),
            ),
            if (onInfoTap != null)
              WScaleAnimation(
                onTap: () {
                  trackAnalyticsClick(
                    elementId: AnalyticsElementId.open(
                      'btn_sino_band_detail_info',
                    ),
                    featureKey: AnalyticsFeatureKey.band,
                  );
                  onInfoTap!();
                },
                hint: infoLabel ?? title,
                semanticsLabel: infoLabel ?? title,
                child: const SizedBox(
                  width: 28,
                  height: 28,
                  child: Icon(Icons.info_rounded, color: dividerGrey, size: 24),
                ),
              ),
          ],
        ),
        SizedBox(height: isMetricAppearance ? 14 : 16),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              valueWidget ??
                  Text(
                    value,
                    style: valueStyle ?? AppTextStyles.displayLBold(context),
                  ),
              if (valueWidget == null &&
                  unit != null &&
                  unit!.isNotEmpty) ...<Widget>[
                const SizedBox(width: 5),
                Text(
                  unit!,
                  style: isMetricAppearance
                      ? AppTextStyles.bodyMRegular(
                          context,
                        ).copyWith(color: stormGrey)
                      : AppTextStyles.bodyXlRegular(context),
                ),
              ],
            ],
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
          SizedBox(height: isMetricAppearance ? 8 : 12),
          Text(
            subtitle!,
            style: isMetricAppearance
                ? AppTextStyles.bodySRegular(
                    context,
                  ).copyWith(color: textGray5c, fontWeight: FontWeight.w500)
                : AppTextStyles.bodyMSemiBold(context).copyWith(color: color),
          ),
        ],
      ],
    );
    return isMetricAppearance
        ? _BandMetricSummarySurface(child: content)
        : BandDetailSurface(child: content);
  }
}

class _BandMetricSummarySurface extends StatelessWidget {
  const _BandMetricSummarySurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: zircon),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: bandCardShadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class BandDetailSectionCard extends StatelessWidget {
  const BandDetailSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.color = primaryColor,
    this.trailing,
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return BandDetailSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.headingSSemiBold(context),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class BandDetailTrendCard extends StatelessWidget {
  const BandDetailTrendCard({
    super.key,
    required this.title,
    required this.averageLabel,
    required this.averageValue,
    required this.points,
    required this.color,
    required this.noDataText,
    this.chartColor,
    this.unit,
  });

  final String title;
  final String averageLabel;
  final String averageValue;
  final List<BandTrendPoint> points;
  final Color color;
  final Color? chartColor;
  final String noDataText;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return BandDetailSectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                averageLabel,
                style: AppTextStyles.bodyXlRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
              Text(
                averageValue,
                style: AppTextStyles.displayMSemiBold(context),
              ),
              if (unit != null && unit!.isNotEmpty) ...<Widget>[
                Text(unit!, style: AppTextStyles.bodyMRegular(context)),
              ],
            ],
          ),
          const SizedBox(height: 16),
          BandDetailTrendChart(
            points: points,
            color: chartColor ?? color,
            noDataText: noDataText,
            unit: unit,
          ),
        ],
      ),
    );
  }
}

class BandDetailStatsRow extends StatelessWidget {
  const BandDetailStatsRow({super.key, required this.items});

  final List<BandDetailStatItem> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var index = 0; index < items.length; index++) ...<Widget>[
          Expanded(child: _BandDetailStatTile(item: items[index])),
          if (index != items.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class BandDetailStatItem {
  const BandDetailStatItem({required this.label, required this.value});

  final String label;
  final String value;
}

class _BandDetailStatTile extends StatelessWidget {
  const _BandDetailStatTile({required this.item});

  final BandDetailStatItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: serviceTileBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.value,
                style: AppTextStyles.headingSSemiBold(
                  context,
                ).copyWith(color: black),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.descriptionLRegular(
                context,
              ).copyWith(color: black),
            ),
          ],
        ),
      ),
    );
  }
}

class BandDetailLoading extends StatelessWidget {
  const BandDetailLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 32;
    return AppShimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: ShimmerBox(
                  width: width / 2,
                  height: 150,
                  borderRadius: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ShimmerBox(
                  width: width / 2,
                  height: 150,
                  borderRadius: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ShimmerBox(width: width, height: 280, borderRadius: 20),
          const SizedBox(height: 14),
          ShimmerBox(width: width, height: 230, borderRadius: 20),
        ],
      ),
    );
  }
}

class BandDetailEmptyState extends StatelessWidget {
  const BandDetailEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.monitor_heart_outlined,
    this.color = stormGrey,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          iconWidget: Icon(icon, size: 52, color: color),
          title: title,
          description: description,
        ),
      ),
    );
  }
}

class BandDetailErrorState extends StatelessWidget {
  const BandDetailErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppErrorWidget(message: message, onRetry: onRetry);
  }
}
