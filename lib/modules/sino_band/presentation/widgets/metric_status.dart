import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_device_entities.dart';
import 'package:sinoai/generated/app_locale_keys.dart';
import 'package:sinoai/utils/text_styles.dart';

const _k = AppLocaleKeys.sino_band;

/// A health verdict for a measured value: a short localized label, a color, and
/// the reference range shown to the user. Keeps the "is this normal?" logic in
/// one place so tiles, detail pages, and result sheets stay consistent.
class MetricStatus {
  const MetricStatus({
    required this.label,
    required this.color,
    required this.range,
  });

  /// Localized status word ("Normal", "Low", "High", …).
  final String label;

  /// Status color (green normal, amber caution, red alert).
  final Color color;

  /// Human-readable healthy reference, e.g. "95–100%".
  final String range;
}

/// Presentation data for a compact colored reference-scale. [marker] is kept
/// in the 0..1 range so every metric can render with the same widget while its
/// clinical reference range stays centralized here.
class MetricLevel {
  const MetricLevel({
    required this.status,
    required this.marker,
    required this.segmentColors,
  });

  final MetricStatus status;
  final double marker;
  final List<Color> segmentColors;
}

// Status palette (independent of the metric's own accent color).
const _ok = bandHealthy; // normal
const _warn = bandWarning; // caution
const _bad = bandCritical; // alert

String get _normal => _k.statusNormal.tr();
String get _low => _k.statusLow.tr();
String get _high => _k.statusHigh.tr();
String get _elevated => _k.statusElevated.tr();

/// Returns the health verdict for a single-value metric, or null if the metric
/// has no defined range (or no value yet).
MetricStatus? metricStatus(BandMetricType type, num? value) {
  if (value == null) return null;
  final v = value.toDouble();
  return switch (type) {
    // SpO2: ≥95 normal, 90–94 low, <90 critical.
    BandMetricType.spo2 =>
      v >= 95
          ? MetricStatus(
              label: _normal,
              color: _ok,
              range: _k.displayRangeSpo2.tr(),
            )
          : v >= 90
          ? MetricStatus(
              label: _low,
              color: _warn,
              range: _k.displayRangeSpo2.tr(),
            )
          : MetricStatus(
              label: _low,
              color: _bad,
              range: _k.displayRangeSpo2.tr(),
            ),
    // Resting heart rate: 60–100 normal, <60 low, >100 high.
    BandMetricType.heartRate =>
      v < 60
          ? MetricStatus(
              label: _low,
              color: _warn,
              range: _k.displayRangeHeartRate.tr(),
            )
          : v <= 100
          ? MetricStatus(
              label: _normal,
              color: _ok,
              range: _k.displayRangeHeartRate.tr(),
            )
          : MetricStatus(
              label: _high,
              color: _bad,
              range: _k.displayRangeHeartRate.tr(),
            ),
    // Body temperature: 36.1–37.2 normal, <36.1 low, 37.3–38 elevated, >38 fever.
    BandMetricType.temperature =>
      v < 36.1
          ? MetricStatus(
              label: _low,
              color: _warn,
              range: _k.displayRangeTemperature.tr(),
            )
          : v <= 37.2
          ? MetricStatus(
              label: _normal,
              color: _ok,
              range: _k.displayRangeTemperature.tr(),
            )
          : v <= 38.0
          ? MetricStatus(
              label: _elevated,
              color: _warn,
              range: _k.displayRangeTemperature.tr(),
            )
          : MetricStatus(
              label: _high,
              color: _bad,
              range: _k.displayRangeTemperature.tr(),
            ),
    BandMetricType.bloodPressure => null, // handled by [bloodPressureStatus]
    // Stress (HRV-derived): 1–39 relaxed, 40–59 medium, 60–100 high.
    BandMetricType.stress =>
      v < 40
          ? MetricStatus(
              label: _normal,
              color: _ok,
              range: _k.displayRangeStress.tr(),
            )
          : v < 60
          ? MetricStatus(
              label: _elevated,
              color: _warn,
              range: _k.displayRangeStress.tr(),
            )
          : MetricStatus(
              label: _high,
              color: _bad,
              range: _k.displayRangeStress.tr(),
            ),
  };
}

/// Returns a visual level scale for a live vital. The result is intentionally
/// absent for metrics that do not have a safe, general-purpose reference range
/// (for example ECG and HRV).
MetricLevel? metricLevelFor(
  BandMetricType type, {
  num? value,
  int? systolic,
  int? diastolic,
}) {
  final MetricStatus? status;
  final double? markerValue;
  final double min;
  final double max;
  final List<Color> colors;

  if (type == BandMetricType.bloodPressure) {
    status = bloodPressureStatus(systolic, diastolic);
    markerValue = systolic?.toDouble();
    min = 80;
    max = 180;
    colors = const <Color>[
      bandBlue,
      bandHealthy,
      bandYellow,
      bandWarning,
      bandCritical,
    ];
  } else {
    status = metricStatus(type, value);
    markerValue = value?.toDouble();
    switch (type) {
      case BandMetricType.heartRate:
        min = 40;
        max = 140;
        colors = const <Color>[
          bandBlue,
          bandHealthy,
          bandYellow,
          bandWarning,
          bandCritical,
        ];
      case BandMetricType.spo2:
        min = 80;
        max = 100;
        colors = const <Color>[bandCritical, bandWarning, bandHealthy];
      case BandMetricType.temperature:
        min = 34;
        max = 41;
        colors = const <Color>[
          bandBlue,
          bandHealthy,
          bandYellow,
          bandWarning,
          bandCritical,
        ];
      case BandMetricType.stress:
        min = 0;
        max = 100;
        colors = const <Color>[bandHealthy, bandYellow, bandCritical];
      case BandMetricType.bloodPressure:
        return null;
    }
  }

  if (status == null || markerValue == null) return null;
  final marker = ((markerValue - min) / (max - min)).clamp(0.0, 1.0);
  return MetricLevel(
    status: status,
    marker: marker.toDouble(),
    segmentColors: colors,
  );
}

/// Small pill showing a metric's health verdict: a colored dot + label, with
/// the reference range appended in muted text. Fades/animates in when shown.
class MetricStatusChip extends StatelessWidget {
  const MetricStatusChip({
    super.key,
    required this.status,
    this.compact = false,
  });

  final MetricStatus status;

  /// Dashboard tiles use compact (dot + label only, no range).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: AppTextStyles.bodyMRegular(context).copyWith(
              color: status.color,
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 6),
            Text(
              status.range,
              style: AppTextStyles.descriptionMRegular(context).copyWith(
                color: status.color.withValues(alpha: 0.7),
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Blood-pressure verdict (ACC/AHA categories) — needs both numbers.
MetricStatus? bloodPressureStatus(int? systolic, int? diastolic) {
  if (systolic == null || diastolic == null) return null;
  final range = _k.displayRangeBloodPressure.tr();
  if (systolic < 120 && diastolic < 80) {
    return MetricStatus(label: _normal, color: _ok, range: range);
  }
  if (systolic < 130 && diastolic < 80) {
    return MetricStatus(label: _elevated, color: _warn, range: range);
  }
  if (systolic < 140 || diastolic < 90) {
    return MetricStatus(label: _high, color: _warn, range: range);
  }
  return MetricStatus(label: _high, color: _bad, range: range);
}
