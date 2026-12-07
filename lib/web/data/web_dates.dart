// 5.4 Dates and numbers as the web boards write them in Vietnamese (spec 038, phase 2): "Chủ nhật,
// 6 tháng 12", "T2" to "CN", "7,0". Pure functions, tested in test/web/web_data_test.dart.
import '../../data/date_utils.dart';

abstract final class WebDates {
  static const List<String> shortWeekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const List<String> longWeekdays = [
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ nhật',
  ];

  /// Monday of the week [day] falls in (the week runs Monday to Sunday).
  static DateTime weekStart(DateTime day) {
    final d = dateOnly(day);
    return DateTime(d.year, d.month, d.day - (d.weekday - 1));
  }

  static List<DateTime> weekDays(DateTime day) {
    final start = weekStart(day);
    return [for (var i = 0; i < 7; i++) DateTime(start.year, start.month, start.day + i)];
  }

  static String shortWeekday(DateTime day) => shortWeekdays[day.weekday - 1];

  /// "Chủ nhật, 6 tháng 12".
  static String longDate(DateTime day) =>
      '${longWeekdays[day.weekday - 1]}, ${day.day} tháng ${day.month}';

  /// "30/11".
  static String dayMonth(DateTime day) => '${day.day}/${day.month}';

  /// "Tuần 10, từ 30/11 đến 6/12" (ISO week number).
  static String weekTitle(DateTime day) {
    final days = weekDays(day);
    return 'Tuần ${isoWeek(day)}, từ ${dayMonth(days.first)} đến ${dayMonth(days.last)}';
  }

  /// ISO 8601 week number: the week with the year's first Thursday is week 1.
  static int isoWeek(DateTime day) {
    final d = dateOnly(day);
    final thursday = DateTime(d.year, d.month, d.day + 4 - d.weekday);
    final firstDay = DateTime(thursday.year);
    return (thursday.difference(firstDay).inDays ~/ 7) + 1;
  }

  /// "7,0" for 70 tenths (scores are stored as tenths: 0 to 100).
  static String score(int tenths) => '${tenths ~/ 10},${tenths % 10}';

  /// "1,4": one decimal, comma.
  static String decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

  /// "32 phút" or "1 giờ 05".
  static String minutes(int minutes) {
    if (minutes < 60) return '$minutes phút';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h giờ' : '$h giờ ${m.toString().padLeft(2, '0')}';
  }

  /// "20:12" for a countdown.
  static String clock(Duration d) {
    final total = d.isNegative ? 0 : d.inSeconds;
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// "09:05"
  static String time(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
