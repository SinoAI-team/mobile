import 'package:flutter/material.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/dashboard_metric_footer.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_status.dart';

/// Shared compact visual for the health-dashboard's per-vital reference level.
/// It intentionally receives a precomputed [MetricLevel], keeping clinical
/// thresholds out of card layout code.
class MetricLevelBar extends StatelessWidget {
  const MetricLevelBar({super.key, required this.level, this.measuredAt});

  final MetricLevel level;
  final DateTime? measuredAt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 24,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const markerWidth = 20.0;
              final markerLeft =
                  (constraints.maxWidth - markerWidth) * level.marker;
              return Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Row(
                      children: <Widget>[
                        for (
                          var index = 0;
                          index < level.segmentColors.length;
                          index++
                        ) ...<Widget>[
                          Expanded(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: level.segmentColors[index],
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const SizedBox(height: 8),
                            ),
                          ),
                          if (index < level.segmentColors.length - 1)
                            const SizedBox(width: 4),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    top: -3,
                    left: markerLeft,
                    child: Icon(
                      Icons.arrow_drop_down_rounded,
                      size: markerWidth,
                      color: level.status.color,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        DashboardMetricFooter(
          key: const ValueKey('metric_level_time_status'),
          measuredAt: measuredAt,
          label: level.status.label,
        ),
      ],
    );
  }
}
