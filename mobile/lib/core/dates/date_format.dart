import 'package:intl/intl.dart';

/// Every date the app shows. Moments are converted to local time here.
abstract final class AppDates {
  /// `26 Dec 2026`
  static String day(DateTime date) =>
      DateFormat('d MMM y').format(date.toLocal());

  /// `20:42`
  static String time(DateTime date) =>
      DateFormat('HH:mm').format(date.toLocal());

  /// `26 Dec 2026 · 20:42`
  static String dayTime(DateTime date) => '${day(date)} · ${time(date)}';

  /// `26 Dec – 29 Dec 2026`
  static String range(DateTime start, DateTime end) => start.year == end.year
      ? '${DateFormat('d MMM').format(start)} – ${day(end)}'
      : '${day(start)} – ${day(end)}';

  /// `Today · 26 Dec 2026`, or just the date.
  static String heading(DateTime date, DateTime now) {
    final days = _dayNumber(now) - _dayNumber(date);
    return switch (days) {
      0 => 'Today · ${day(date)}',
      1 => 'Yesterday · ${day(date)}',
      _ => day(date),
    };
  }

  /// `5 min ago`, `2 h ago`, or the date for anything older than a day.
  static String ago(DateTime date, DateTime now) {
    final passed = now.difference(date);
    if (passed.inMinutes < 1) return 'Just now';
    if (passed.inHours < 1) return '${passed.inMinutes} min ago';
    if (passed.inDays < 1) return '${passed.inHours} h ago';
    return dayTime(date);
  }

  static bool sameDay(DateTime a, DateTime b) => _dayNumber(a) == _dayNumber(b);

  static int _dayNumber(DateTime date) {
    final local = date.toLocal();
    return DateTime.utc(
          local.year,
          local.month,
          local.day,
        ).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }
}
