import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/generated/assets.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';

class SinoMetricSpec {
  const SinoMetricSpec({
    required this.title,
    required this.unit,
    required this.icon,
    required this.color,
    this.subtitle = '',
    this.liveType,
    this.asset,
  });

  final String title;
  final String unit;
  final IconData icon;
  final Color color;
  final String subtitle;
  final String? asset;
  final BandMetricType? liveType;

  Color get detailSummaryIconColor => primaryColor;

  static final sleep = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsSleep,
    subtitle: AppLocaleKeys.sino_band.metricsSleepSub,
    unit: '',
    icon: Icons.bedtime,
    color: bandSleepDeep,
    asset: Assets.bandSleep,
  );
  static final heartRate = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsHeartRate,
    subtitle: AppLocaleKeys.sino_band.metricsHeartRateSub,
    unit: AppLocaleKeys.sino_band.displayUnitBpm,
    icon: Icons.favorite,
    color: bandHeartRate,
    asset: Assets.bandHeartRate,
    liveType: BandMetricType.heartRate,
  );
  static final bloodPressure = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsBloodPressure,
    subtitle: AppLocaleKeys.sino_band.metricsBloodPressureSub,
    unit: '',
    icon: Icons.monitor_heart,
    color: bandWarning,
    asset: Assets.bandBloodPressure,
    liveType: BandMetricType.bloodPressure,
  );
  static final spo2 = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsSpo2,
    subtitle: AppLocaleKeys.sino_band.metricsSpo2Sub,
    unit: AppLocaleKeys.sino_band.displayUnitPercent,
    icon: Icons.bloodtype,
    color: bandCyan,
    asset: Assets.bandOxygen,
    liveType: BandMetricType.spo2,
  );
  static final temperature = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsTemperature,
    subtitle: AppLocaleKeys.sino_band.metricsTemperatureSub,
    unit: AppLocaleKeys.sino_band.displayUnitCelsius,
    icon: Icons.thermostat,
    color: bandTemperature,
    asset: Assets.bandTempurature,
    liveType: BandMetricType.temperature,
  );
  static final stress = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsStress,
    subtitle: AppLocaleKeys.sino_band.metricsStressSub,
    unit: '',
    icon: Icons.psychology_outlined,
    color: bandPurple,
    asset: Assets.bandStress,
    liveType: BandMetricType.stress,
  );
  static final met = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsMet,
    subtitle: AppLocaleKeys.sino_band.metricsMetSub,
    unit: '',
    icon: Icons.local_fire_department_outlined,
    color: bandMint,
  );
  static final weight = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsWeight,
    subtitle: AppLocaleKeys.sino_band.metricsWeightSub,
    unit: AppLocaleKeys.sino_band.displayUnitKg,
    icon: Icons.scale,
    color: bandBlue,
    asset: Assets.bandBodyWeight,
  );
  static final ecg = SinoMetricSpec(
    title: AppLocaleKeys.sino_band.metricsEcg,
    subtitle: AppLocaleKeys.sino_band.metricsEcgSub,
    unit: '',
    icon: Icons.show_chart,
    color: bandEcg,
    asset: Assets.bandEcg,
  );

  static final grid = <SinoMetricSpec>[
    sleep,
    heartRate,
    bloodPressure,
    spo2,
    temperature,
    stress,
    met,
    ecg,
  ];

  /// Metrics currently visible on the health dashboard.
  ///
  /// Temperature remains in [grid] because history and detail flows still use
  /// it; only its dashboard card is temporarily hidden.
  static final dashboardGrid = grid
      .where((spec) => !identical(spec, temperature))
      .toList(growable: false);
}
