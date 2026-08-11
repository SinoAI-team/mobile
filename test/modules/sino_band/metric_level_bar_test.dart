import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/assets/color/colors.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_level_bar.dart';
import 'package:sinoai/modules/sino_band/presentation/widgets/metric_status.dart';

void main() {
  testWidgets('shows time and status with the same muted text color', (
    tester,
  ) async {
    const status = MetricStatus(
      label: 'Normal',
      color: bandHealthy,
      range: '60–100',
    );
    const level = MetricLevel(
      status: status,
      marker: 0.4,
      segmentColors: <Color>[bandHealthy, bandWarning],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MetricLevelBar(
            level: level,
            measuredAt: DateTime(2026, 7, 14, 7, 43),
          ),
        ),
      ),
    );

    expect(find.text('07:43 / Normal'), findsOneWidget);
    expect(find.byType(MetricStatusChip), findsNothing);
    expect(
      find.byKey(const ValueKey('metric_level_time_status')),
      findsOneWidget,
    );
    final footer = tester.widget<Text>(find.text('07:43 / Normal'));
    expect(footer.style?.color, stormGrey);
  });
}
