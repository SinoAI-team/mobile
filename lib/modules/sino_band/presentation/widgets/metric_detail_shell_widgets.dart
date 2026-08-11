part of '../pages/metric_detail_page.dart';

/// The metric's illustrated icon (webp) when it has one, else its Material icon.
/// Shared by the dashboard tile and detail header so both show the same art.
class MetricIcon extends StatelessWidget {
  const MetricIcon({super.key, required this.spec, this.size = 46});
  final SinoMetricSpec spec;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = spec.asset;
    if (asset != null) {
      return Image.asset(asset, width: size, height: size, fit: BoxFit.contain);
    }
    return Icon(spec.icon, size: size * 0.82, color: spec.color);
  }
}

class _Scaffold extends StatelessWidget {
  const _Scaffold({required this.spec, required this.child});
  final SinoMetricSpec spec;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${now.year}-${_two(now.month)}-${_two(now.day)}';
    return ScreenWrapper(
      title: spec.title.tr(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.chevron_left, color: dividerGrey),
                    const SizedBox(width: 24),
                    Text(
                      date,
                      style: AppTextStyles.bodyMMedium(
                        context,
                      ).copyWith(color: stormGrey),
                    ),
                    const SizedBox(width: 24),
                    const Icon(Icons.chevron_right, color: dividerGrey),
                  ],
                ),
                if (spec.liveType != null)
                  Positioned(
                    right: 4,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.info_outline,
                        size: 20,
                        color: stormGrey,
                      ),
                      onPressed: () {
                        _trackMetricDetailClick('btn_sino_band_metric_info');
                        showMetricInfoSheet(context, spec);
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  static String _two(int n) => n < 10 ? '0$n' : '$n';
}
