import 'package:flutter_test/flutter_test.dart';
import 'package:sinoai/modules/sino_band/domain/entity/band_detail_date_policy.dart';

void main() {
  group('BandDetailDatePolicy', () {
    final now = DateTime(2026, 7, 10, 16, 53);

    test('compares calendar dates without their time component', () {
      expect(
        BandDetailDatePolicy.isToday(DateTime(2026, 7, 10), now: now),
        isTrue,
      );
      expect(
        BandDetailDatePolicy.isFuture(DateTime(2026, 7, 10, 23, 59), now: now),
        isFalse,
      );
    });

    test('moves to the previous calendar day', () {
      expect(
        BandDetailDatePolicy.previousDay(DateTime(2026, 7, 10, 8)),
        DateTime(2026, 7, 9),
      );
    });

    test('does not move beyond today', () {
      expect(
        BandDetailDatePolicy.nextDay(DateTime(2026, 7, 10), now: now),
        DateTime(2026, 7, 10),
      );
      expect(
        BandDetailDatePolicy.nextDay(DateTime(2026, 7, 9), now: now),
        DateTime(2026, 7, 10),
      );
    });
  });
}
