import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/utils/text_styles.dart';

/// Shared footer for dashboard indicators. Time and status intentionally use
/// the same neutral color so the indicator carries the visual emphasis.
class DashboardMetricFooter extends StatelessWidget {
  const DashboardMetricFooter({super.key, this.measuredAt, this.label});

  final DateTime? measuredAt;
  final String? label;

  String? get _formattedTime {
    final value = measuredAt;
    if (value == null) return null;
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final time = _formattedTime;
    final status = label?.trim();
    final hasStatus = status != null && status.isNotEmpty;
    final text = switch ((time, hasStatus)) {
      (final String time, true) => '$time / $status',
      (final String time, false) => time,
      (null, true) => status!,
      (null, false) => '',
    };
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.descriptionLRegular(
        context,
      ).copyWith(color: stormGrey, fontWeight: FontWeight.w600),
    );
  }
}
