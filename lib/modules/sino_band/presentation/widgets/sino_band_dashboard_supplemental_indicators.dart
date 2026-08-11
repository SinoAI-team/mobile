import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/dashboard_metric_footer.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/ecg_wave_view.dart';

class SinoBandDashboardSleepIndicator extends StatelessWidget {
  const SinoBandDashboardSleepIndicator({
    super.key,
    required this.sleep,
    this.measuredAt,
    this.qualityLabel,
  });

  final SleepSummary sleep;
  final DateTime? measuredAt;
  final String? qualityLabel;

  @override
  Widget build(BuildContext context) {
    final stages = <({int minutes, Color color})>[
      (minutes: sleep.deepMin, color: bandSleepDeep),
      (minutes: sleep.lightMin, color: bandSleepLight),
      (minutes: sleep.remMin, color: bandBlue),
      (minutes: sleep.awakeMin, color: bandWarning),
    ].where((stage) => stage.minutes > 0).toList();
    if (stages.isEmpty) return const SizedBox.shrink();
    return _DashboardSupplementalLayout(
      indicator: SizedBox(
        key: const ValueKey('dashboard_sleep_stage_bar'),
        height: 24,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Row(
            children: <Widget>[
              for (var index = 0; index < stages.length; index++) ...<Widget>[
                Expanded(
                  flex: stages[index].minutes,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: stages[index].color,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const SizedBox(height: 8),
                  ),
                ),
                if (index < stages.length - 1) const SizedBox(width: 4),
              ],
            ],
          ),
        ),
      ),
      footer: DashboardMetricFooter(
        measuredAt: measuredAt,
        label: qualityLabel,
      ),
    );
  }
}

class SinoBandDashboardMetIndicator extends StatelessWidget {
  const SinoBandDashboardMetIndicator({
    super.key,
    required this.value,
    required this.intensityLabel,
    this.measuredAt,
  });

  final double value;
  final String intensityLabel;
  final DateTime? measuredAt;

  @override
  Widget build(BuildContext context) {
    final marker = ((value - 1) / 11).clamp(0.0, 1.0).toDouble();
    return _DashboardSupplementalLayout(
      indicator: _DashboardMarkerScale(
        key: const ValueKey('dashboard_met_intensity_bar'),
        marker: marker,
        markerColor: bandMint,
        segments: const <({int flex, Color color})>[
          (flex: 2, color: bandBlue),
          (flex: 3, color: bandHealthy),
          (flex: 6, color: bandWarning),
        ],
      ),
      footer: DashboardMetricFooter(
        measuredAt: measuredAt,
        label: intensityLabel,
      ),
    );
  }
}

class SinoBandDashboardEcgIndicator extends StatelessWidget {
  const SinoBandDashboardEcgIndicator({
    super.key,
    required this.samples,
    required this.resultLabel,
    this.measuredAt,
  });

  final List<double> samples;
  final String resultLabel;
  final DateTime? measuredAt;

  @override
  Widget build(BuildContext context) {
    return _DashboardSupplementalLayout(
      indicator: SizedBox(
        key: const ValueKey('dashboard_ecg_waveform'),
        height: 24,
        child: samples.length >= 2
            ? EcgWaveView(samples: samples, color: bandEcg, height: 24)
            : Divider(color: bandEcg.withValues(alpha: 0.22), height: 8),
      ),
      footer: DashboardMetricFooter(measuredAt: measuredAt, label: resultLabel),
    );
  }
}

class _DashboardSupplementalLayout extends StatelessWidget {
  const _DashboardSupplementalLayout({
    required this.indicator,
    required this.footer,
  });

  final Widget indicator;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[indicator, const SizedBox(height: 6), footer],
  );
}

class _DashboardMarkerScale extends StatelessWidget {
  const _DashboardMarkerScale({
    super.key,
    required this.marker,
    required this.markerColor,
    required this.segments,
  });

  final double marker;
  final Color markerColor;
  final List<({int flex, Color color})> segments;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 24,
    child: LayoutBuilder(
      builder: (context, constraints) {
        const markerWidth = 20.0;
        final markerLeft = (constraints.maxWidth - markerWidth) * marker;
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
                    index < segments.length;
                    index++
                  ) ...<Widget>[
                    Expanded(
                      flex: segments[index].flex,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: segments[index].color,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const SizedBox(height: 8),
                      ),
                    ),
                    if (index < segments.length - 1) const SizedBox(width: 4),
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
                color: markerColor,
              ),
            ),
          ],
        );
      },
    ),
  );
}
