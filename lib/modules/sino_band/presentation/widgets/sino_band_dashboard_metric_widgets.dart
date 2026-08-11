part of '../pages/sino_band_dashboard_page.dart';

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.state});
  final SinoBandConnectionState state;

  @override
  Widget build(BuildContext context) {
    final columns = <List<Widget>>[<Widget>[], <Widget>[]];
    final specs = SinoMetricSpec.dashboardGrid
        .where(_isSupported)
        .toList(growable: false);

    for (var index = 0; index < specs.length; index++) {
      final spec = specs[index];
      columns[index % columns.length].add(
        Semantics(
          sortKey: OrdinalSortKey(index.toDouble()),
          child: _MetricTile(
            key: ValueKey<String>(spec.title),
            spec: spec,
            value: _valueFor(spec),
            level: _levelFor(spec),
            measuredAt: _measuredAtFor(spec),
            supplementalIndicator: _supplementalIndicatorFor(spec),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: _MetricColumn(children: columns.first)),
        const SizedBox(width: 12),
        Expanded(child: _MetricColumn(children: columns.last)),
      ],
    );
  }

  /// Hides tiles this band model cannot produce, using the bind-time
  /// capability report (e.g. VIGOR has no ECG electrode: tapping its tile
  /// only ever ends in a 60s timeout). Before a bind reports capabilities
  /// (null), every tile stays visible — the previous behaviour.
  bool _isSupported(SinoMetricSpec spec) {
    final caps = state.capabilities;
    if (caps == null) return true;
    if (identical(spec, SinoMetricSpec.ecg)) return caps.ecg;
    if (identical(spec, SinoMetricSpec.sleep)) return caps.sleep;
    final live = spec.liveType;
    if (live != null) return caps.supports(live);
    return true; // derived tiles (MET) need no dedicated sensor
  }

  String? _valueFor(SinoMetricSpec spec) {
    if (identical(spec, SinoMetricSpec.sleep)) {
      final sleep = state.sleep;
      if (sleep == null) return null;
      final h = sleep.asleepMin ~/ 60;
      final m = sleep.asleepMin % 60;
      return _k.displayDurationHoursMinutes.tr(
        namedArgs: {
          'hours': '$h',
          'hour_unit': _k.hourShort.tr(),
          'minutes': '$m',
          'minute_unit': _k.minShort.tr(),
        },
      );
    }
    // MET is a derived activity-intensity ESTIMATE (no live SDK metric) — the
    // "~" makes clear it's approximate, not a measured vital.
    if (identical(spec, SinoMetricSpec.met)) {
      final met = state.lastMet;
      return met == null ? null : '~${met.toStringAsFixed(1)}';
    }
    // ECG is a one-shot measurement (no live SDK stream), so the tile mirrors
    // the last saved reading's pulse instead of a dead "--".
    if (identical(spec, SinoMetricSpec.ecg)) {
      return state.lastEcg?.toString();
    }
    return switch (spec.liveType) {
      BandMetricType.heartRate => state.lastHeartRate?.toString(),
      BandMetricType.spo2 => state.lastSpo2?.toString(),
      BandMetricType.temperature => state.lastTemperature?.toStringAsFixed(1),
      BandMetricType.bloodPressure =>
        (state.lastSystolic != null && state.lastDiastolic != null)
            ? '${state.lastSystolic}/${state.lastDiastolic}'
            : null,
      BandMetricType.stress => state.lastStress?.toString(),
      null => null, // weight / MET — profile/backend later
    };
  }

  MetricLevel? _levelFor(SinoMetricSpec spec) {
    final type = spec.liveType;
    if (type == null) return null;
    if (type == BandMetricType.bloodPressure) {
      return metricLevelFor(
        type,
        systolic: state.lastSystolic,
        diastolic: state.lastDiastolic,
      );
    }
    final value = switch (type) {
      BandMetricType.heartRate => state.lastHeartRate,
      BandMetricType.spo2 => state.lastSpo2,
      BandMetricType.temperature => state.lastTemperature,
      BandMetricType.stress => state.lastStress,
      BandMetricType.bloodPressure => null,
    };
    return metricLevelFor(type, value: value);
  }

  DateTime? _measuredAtFor(SinoMetricSpec spec) {
    final type = spec.liveType;
    return type == null ? null : state.lastMetricAt[type];
  }

  Widget? _supplementalIndicatorFor(SinoMetricSpec spec) {
    if (identical(spec, SinoMetricSpec.sleep)) {
      final sleep = state.sleep;
      if (sleep == null || sleep.asleepMin <= 0) return null;
      return SinoBandDashboardSleepIndicator(
        sleep: sleep,
        measuredAt: state.lastSleepAt,
        qualityLabel: _sleepQualityLabel(sleep.score),
      );
    }
    if (identical(spec, SinoMetricSpec.met)) {
      final met = state.lastMet;
      if (met == null) return null;
      return SinoBandDashboardMetIndicator(
        value: met,
        measuredAt: state.lastMetAt,
        intensityLabel: met < 3
            ? _k.activityLow.tr()
            : met < 6
            ? _k.activityMid.tr()
            : _k.activityHigh.tr(),
      );
    }
    if (identical(spec, SinoMetricSpec.ecg)) {
      if (state.lastEcg == null) return null;
      final verdict = state.lastEcgResult?.trim().toLowerCase();
      return SinoBandDashboardEcgIndicator(
        samples: state.lastEcgSamples,
        measuredAt: state.lastEcgAt,
        resultLabel: verdict == 'normal'
            ? _k.ecgPageNormal.tr()
            : _k.ecgMeasured.tr(),
      );
    }
    return null;
  }

  String? _sleepQualityLabel(int? score) => score == null
      ? null
      : score >= 80
      ? _k.detailUiQualityGood.tr()
      : score >= 50
      ? _k.detailUiQualityAverage.tr()
      : _k.detailUiQualityLow.tr();
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (var index = 0; index < children.length; index++) ...<Widget>[
          children[index],
          if (index < children.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    super.key,
    required this.spec,
    required this.value,
    required this.level,
    required this.measuredAt,
    required this.supplementalIndicator,
  });

  final SinoMetricSpec spec;
  final String? value;
  final MetricLevel? level;
  final DateTime? measuredAt;
  final Widget? supplementalIndicator;

  /// Sleep and ECG have dedicated rich pages; the rest share the generic
  /// live-metric detail page.
  Widget _detailPage() {
    if (identical(spec, SinoMetricSpec.sleep)) {
      return const UnifiedSleepDetailPage();
    }
    if (identical(spec, SinoMetricSpec.ecg)) return const EcgDetailPage();
    if (identical(spec, SinoMetricSpec.met)) return const MetDetailPage();
    if (spec.liveType != null) {
      return VitalDetailPage(spec: spec, initialValueText: value);
    }
    return MetricDetailPage(spec: spec, initialValueText: value);
  }

  @override
  Widget build(BuildContext context) {
    return BouncingWidget(
      onTap: () {
        _trackBandDashboardClick('card_sino_band_metric');
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: RouteName.sinoBandMetricDetail),
            builder: (_) => _detailPage(),
          ),
        );
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: serviceTileBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      spec.title.tr(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMRegular(
                        context,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 16, color: dividerGrey),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                spec.subtitle.tr(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.descriptionMRegular(
                  context,
                ).copyWith(color: stormGrey, height: 1.25),
              ),
              const SizedBox(height: 16),
              // Reference-style: the illustrated icon in a rounded-square
              // badge on the left, the value beside it.
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: spec.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: MetricIcon(spec: spec, size: 30),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    // The full value and localized unit shrink as one group,
                    // so three-digit readings never become "1..." in compact
                    // tiles.
                    child: DashboardMetricValue(
                      value: value,
                      unit: spec.unit.isEmpty ? '' : spec.unit.tr(),
                      canMeasure: spec.liveType != null,
                      measureLabel: _k.measure.tr(),
                      unavailableLabel: _k.displayUnavailable.tr(),
                      accentColor: spec.color,
                    ),
                  ),
                ],
              ),
              if (level != null) ...<Widget>[
                const SizedBox(height: 10),
                MetricLevelBar(level: level!, measuredAt: measuredAt),
              ] else if (supplementalIndicator != null) ...<Widget>[
                const SizedBox(height: 10),
                supplementalIndicator!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Android-only: prompts the Doze exemption so OEM battery killers
/// (Xiaomi/Samsung) don't end the background band link. Hidden once granted
/// (see [SinoBandConnectionState.needsBatteryExemption]).
