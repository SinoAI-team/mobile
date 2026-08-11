abstract final class BandDetailDatePolicy {
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool isToday(DateTime date, {DateTime? now}) =>
      dateOnly(date) == dateOnly(now ?? DateTime.now());

  static bool isFuture(DateTime date, {DateTime? now}) =>
      dateOnly(date).isAfter(dateOnly(now ?? DateTime.now()));

  static bool canMoveNext(DateTime date, {DateTime? now}) =>
      dateOnly(date).isBefore(dateOnly(now ?? DateTime.now()));

  static DateTime previousDay(DateTime date) =>
      dateOnly(date).subtract(const Duration(days: 1));

  static DateTime nextDay(DateTime date, {DateTime? now}) {
    final next = dateOnly(date).add(const Duration(days: 1));
    final today = dateOnly(now ?? DateTime.now());
    return next.isAfter(today) ? today : next;
  }
}
