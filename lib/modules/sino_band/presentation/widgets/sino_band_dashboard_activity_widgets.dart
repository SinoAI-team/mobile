part of '../pages/sino_band_dashboard_page.dart';

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.state});
  final SinoBandConnectionState state;

  @override
  Widget build(BuildContext context) {
    final cal = state.caloriesKcal?.round();
    final steps = state.steps;
    final dist = state.distanceM?.round();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: bandCardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _ActivityCard(
            icon: Icons.local_fire_department,
            color: _kcalColor,
            title: _k.calories.tr(),
            value: cal?.toString() ?? _k.displayUnavailable.tr(),
            sub: _k.displayActivityCalorieGoal.tr(),
            kind: ActivityKind.calories,
          ),
          _ActivityCard(
            icon: Icons.directions_walk,
            color: _stepColor,
            title: _k.steps.tr(),
            value: steps?.toString() ?? _k.displayUnavailable.tr(),
            sub: _k.displayActivityStepsGoal.tr(),
            kind: ActivityKind.steps,
          ),
          _ActivityCard(
            icon: Icons.route,
            color: _distColor,
            title: _k.distance.tr(),
            value: dist?.toString() ?? _k.displayUnavailable.tr(),
            sub: _k.displayActivityDistanceGoal.tr(),
            kind: ActivityKind.distance,
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.sub,
    required this.kind,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String sub;
  final ActivityKind kind;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      // Tap → the activity detail (goal ring + all three totals + activity level).
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _trackBandDashboardClick('card_sino_band_activity');
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(
                name: RouteName.sinoBandActivityDetail,
              ),
              builder: (_) => ActivityDetailPage(kind: kind),
            ),
          );
        },
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              title,
              style: AppTextStyles.descriptionLRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTextStyles.headingMMedium(
                context,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              sub,
              style: AppTextStyles.descriptionMRegular(
                context,
              ).copyWith(color: stormGrey),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width entry into the multi-day trends view.
class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _trackBandDashboardClick('card_sino_band_history');
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: RouteName.sinoBandHistory),
            builder: (_) => const BandHistoryPage(),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: bandCardShadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.timeline, color: primaryColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _k.historyTitle.tr(),
                    style: AppTextStyles.bodyLRegular(
                      context,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    _k.historyWindow.tr(),
                    style: AppTextStyles.descriptionLRegular(
                      context,
                    ).copyWith(color: stormGrey, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: stormGrey),
          ],
        ),
      ),
    );
  }
}
