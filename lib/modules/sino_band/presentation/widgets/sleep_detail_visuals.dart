part of '../pages/sleep_detail_page.dart';

String _fmtMin(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  const k = AppLocaleKeys.sino_band;
  return k.displayDurationHoursMinutes.tr(
    namedArgs: {
      'hours': '$h',
      'hour_unit': k.hourShort.tr(),
      'minutes': '$m',
      'minute_unit': k.minShort.tr(),
    },
  );
}

/// A hypnogram-style stacked bar: deep / light / awake proportions in one line,
/// revealed left-to-right on open.
class _SleepStagesBar extends StatelessWidget {
  const _SleepStagesBar({required this.sleep});
  final SleepSummary sleep;

  @override
  Widget build(BuildContext context) {
    final segs = <({Color c, int m})>[
      (c: _deepColor, m: sleep.deepMin),
      (c: _lightColor, m: sleep.lightMin),
      (c: _awakeColor, m: sleep.awakeMin),
    ].where((s) => s.m > 0).toList();
    if (segs.isEmpty) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 14,
          width: double.infinity,
          child: Stack(
            children: [
              const ColoredBox(color: zircon, child: SizedBox.expand()),
              FractionallySizedBox(
                widthFactor: t,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    for (final s in segs)
                      Expanded(
                        flex: s.m,
                        child: ColoredBox(color: s.c),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepDonutPainter extends CustomPainter {
  _SleepDonutPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 20.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - stroke / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = zircon;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    if (sweep > 0.001) {
      final fill = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = _deepColor;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, fill);
    }
  }

  @override
  bool shouldRepaint(_SleepDonutPainter old) => old.progress != progress;
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.color,
    required this.label,
    required this.minutes,
    required this.total,
  });
  final Color color;
  final String label;
  final int? minutes;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final fraction = (minutes != null && total != null && total! > 0)
        ? (minutes! / total!).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: AppTextStyles.bodyMRegular(context)),
            ),
            Text(
              minutes != null ? _fmtMin(minutes!) : _k.displayUnavailable.tr(),
              style: AppTextStyles.bodyMSemiBold(context),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 7,
            backgroundColor: zircon,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
