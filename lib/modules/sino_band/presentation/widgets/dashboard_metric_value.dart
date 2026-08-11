import 'package:flutter/material.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/utils/text_styles.dart';

/// Responsive value/unit group used by compact Sino Band dashboard tiles.
///
/// The full value is always retained. When a localized unit makes the group
/// wider than the available tile space, both parts scale down together instead
/// of truncating the measurement with an ellipsis.
class DashboardMetricValue extends StatelessWidget {
  const DashboardMetricValue({
    super.key,
    required this.value,
    required this.unit,
    required this.canMeasure,
    required this.measureLabel,
    required this.unavailableLabel,
    required this.accentColor,
    this.valueWidget,
  });

  final String? value;
  final String unit;
  final bool canMeasure;
  final String measureLabel;
  final String unavailableLabel;
  final Color accentColor;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final currentValue = value;
    if (currentValue != null) {
      if (valueWidget != null) {
        return KeyedSubtree(
          key: ValueKey<String>(currentValue),
          child: valueWidget!,
        );
      }
      return RichText(
        key: ValueKey<String>(currentValue),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        text: TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: currentValue,
              style: AppTextStyles.displayMMedium(
                context,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            if (unit.isNotEmpty)
              TextSpan(
                text: ' $unit',
                style: AppTextStyles.descriptionLRegular(
                  context,
                ).copyWith(color: stormGrey),
              ),
          ],
        ),
      );
    }
    if (canMeasure) {
      return Row(
        key: const ValueKey<String>('__measure__'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            measureLabel,
            style: AppTextStyles.bodyLRegular(
              context,
            ).copyWith(color: accentColor, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 3),
          Icon(Icons.chevron_right, size: 16, color: accentColor),
        ],
      );
    }
    return Text(
      unavailableLabel,
      key: const ValueKey<String>('__dash__'),
      style: AppTextStyles.displayMMedium(
        context,
      ).copyWith(fontWeight: FontWeight.w700),
    );
  }
}
