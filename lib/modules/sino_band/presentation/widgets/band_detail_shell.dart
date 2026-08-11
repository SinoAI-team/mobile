import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/core/services/analytics_interaction_tracker.dart';
import 'package:sinoai/globals/widgets/interactions/w_scale.dart';
import 'package:sinoai/globals/widgets/wrappers/screen_wrapper.dart';
import 'package:sinoai/modules/analytics/domain/entity/analytics_taxonomy.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';
import 'package:sinoai/utils/text_styles.dart';

class BandDetailPageShell extends StatelessWidget {
  const BandDetailPageShell({
    super.key,
    required this.title,
    required this.selectedDate,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onDateTap,
    required this.previousDayLabel,
    required this.nextDayLabel,
    required this.calendarLabel,
    required this.child,
    this.onShare,
    this.shareLabel,
  });

  final String title;
  final DateTime selectedDate;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onDateTap;
  final String previousDayLabel;
  final String nextDayLabel;
  final String calendarLabel;
  final VoidCallback? onShare;
  final String? shareLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      title: title,
      backgroundColor: backgroundGrey,
      actions: <Widget>[
        if (onShare != null)
          BandDetailAppBarAction(
            icon: Icons.ios_share_outlined,
            onTap: () {
              _trackDetailClick('btn_sino_band_detail_share');
              onShare!();
            },
            label: shareLabel ?? title,
          ),
        BandDetailAppBarAction(
          icon: Icons.calendar_month_outlined,
          onTap: () {
            _trackDetailClick('btn_sino_band_date_picker');
            onDateTap();
          },
          label: calendarLabel,
        ),
      ],
      child: Column(
        children: <Widget>[
          BandDetailDateNavigator(
            selectedDate: selectedDate,
            onPreviousDay: () {
              _trackDetailClick('btn_sino_band_day_previous');
              onPreviousDay();
            },
            onNextDay: () {
              _trackDetailClick('btn_sino_band_day_next');
              onNextDay();
            },
            onDateTap: () {
              _trackDetailClick('btn_sino_band_date_picker');
              onDateTap();
            },
            previousDayLabel: previousDayLabel,
            nextDayLabel: nextDayLabel,
            calendarLabel: calendarLabel,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

void _trackDetailClick(String elementId) {
  trackAnalyticsClick(
    elementId: AnalyticsElementId.open(elementId),
    featureKey: AnalyticsFeatureKey.band,
    position: 'detail',
  );
}

class BandDetailAppBarAction extends StatelessWidget {
  const BandDetailAppBarAction({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return WScaleAnimation(
      onTap: onTap,
      hint: label,
      semanticsLabel: label,
      child: SizedBox(
        width: 40,
        height: 44,
        child: Icon(icon, size: 24, color: tangoroa),
      ),
    );
  }
}

class BandDetailDateNavigator extends StatelessWidget {
  const BandDetailDateNavigator({
    super.key,
    required this.selectedDate,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onDateTap,
    required this.previousDayLabel,
    required this.nextDayLabel,
    required this.calendarLabel,
  });

  final DateTime selectedDate;
  final VoidCallback onPreviousDay;
  final VoidCallback onNextDay;
  final VoidCallback onDateTap;
  final String previousDayLabel;
  final String nextDayLabel;
  final String calendarLabel;

  @override
  Widget build(BuildContext context) {
    final canMoveNext = BandDetailDatePolicy.canMoveNext(selectedDate);
    return ColoredBox(
      color: backgroundGrey,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: <Widget>[
            _DateArrow(
              icon: Icons.arrow_left_rounded,
              onTap: onPreviousDay,
              label: previousDayLabel,
            ),
            Expanded(
              child: WScaleAnimation(
                onTap: onDateTap,
                hint: calendarLabel,
                semanticsLabel: calendarLabel,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    _formatDate(selectedDate),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headingMSemiBold(
                      context,
                    ).copyWith(color: stormGrey),
                  ),
                ),
              ),
            ),
            _DateArrow(
              icon: Icons.arrow_right_rounded,
              onTap: onNextDay,
              label: nextDayLabel,
              isDisabled: !canMoveNext,
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.day.toString().padLeft(2, '0')}';
}

class _DateArrow extends StatelessWidget {
  const _DateArrow({
    required this.icon,
    required this.onTap,
    required this.label,
    this.isDisabled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    return WScaleAnimation(
      onTap: onTap,
      isDisabled: isDisabled,
      hint: label,
      semanticsLabel: label,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, size: 44, color: isDisabled ? dividerGrey : iconGrey),
      ),
    );
  }
}
