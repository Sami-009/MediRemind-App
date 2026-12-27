import 'package:intl/intl.dart';

class DT {
  static String todayKey([DateTime? d]) {
    final now = d ?? DateTime.now();
    return DateFormat('yyyy-MM-dd').format(DateTime(now.year, now.month, now.day));
  }
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime parseKey(String key) => DateTime.parse(key);
  static String fmtDate(DateTime d) => DateFormat('EEE, d MMM yyyy').format(d);
  static String fmtShort(DateTime d) => DateFormat('d MMM').format(d);
  static String fmtLong(DateTime d) => DateFormat('d MMM yyyy').format(d);
  static String fmtMonth(DateTime d) => DateFormat('MMMM yyyy').format(d);
  static String fmtTime(int hour, int minute) => DateFormat('h:mm a').format(DateTime(2000,1,1,hour,minute));
  static String fmtMinutes(int minutes) => fmtTime(minutes ~/ 60, minutes % 60);
  static int toMinutes(int h, int m) => h * 60 + m;
  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    if (h < 21) return 'Good evening';
    return 'Good night';
  }
  static bool sameDay(DateTime a, DateTime b) => a.year==b.year && a.month==b.month && a.day==b.day;
  static List<DateTime> daysInMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final next = DateTime(month.year, month.month + 1, 1);
    final days = <DateTime>[];
    for (var d = first; d.isBefore(next); d = d.add(const Duration(days: 1))) { days.add(d); }
    return days;
  }
}
