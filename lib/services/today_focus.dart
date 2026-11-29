// 5.1 Hôm nay stats (spec 027 D7): minutes focused and times distracted today, for the "Tập trung"
// and "Xao nhãng" cards. Pure: takes the stored sessions, returns two numbers.
import '../data/date_utils.dart';
import '../data/models/session.dart';

class TodayFocus {
  const TodayFocus({required this.minutes, required this.distractions});

  static const TodayFocus none = TodayFocus(minutes: 0, distractions: 0);

  /// Whole minutes focused in sessions that started today.
  final int minutes;

  /// Times the student left the app during those sessions.
  final int distractions;

  /// Sums the sessions whose start falls on [today] (local date).
  static TodayFocus from(Iterable<Session> sessions, DateTime today) {
    final day = dateOnly(today);
    var seconds = 0;
    var distractions = 0;
    for (final session in sessions) {
      if (dateOnly(session.start) != day) continue;
      seconds += session.focusedSeconds;
      distractions += session.distractionCount;
    }
    return TodayFocus(minutes: seconds ~/ 60, distractions: distractions);
  }
}
