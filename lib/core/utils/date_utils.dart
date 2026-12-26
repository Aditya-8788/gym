/// Small date helpers used by the progress feature.
class AppDateUtils {
  AppDateUtils._();

  static const List<String> weekdayShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Monday of the week [d] belongs to.
  static DateTime startOfWeek(DateTime d) =>
      dayOnly(d).subtract(Duration(days: d.weekday - 1));

  static String shortDate(DateTime d) => '${d.day} ${monthShort[d.month - 1]}';

  static String friendly(DateTime d, {DateTime? now}) {
    final today = dayOnly(now ?? DateTime.now());
    final day = dayOnly(d);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return weekdayShort[d.weekday - 1];
    return shortDate(d);
  }

  static String greeting([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
