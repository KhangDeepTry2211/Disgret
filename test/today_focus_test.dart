// 5.1 Hôm nay stats (spec 027 D7): today's focus minutes and distractions from stored sessions.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/services/today_focus.dart';

Session _session(DateTime start, {int seconds = 0, int distractions = 0}) => Session(
  id: '${start.microsecondsSinceEpoch}',
  habitId: 'h',
  start: start,
  plannedMinutes: 25,
  focusedSeconds: seconds,
  distractionCount: distractions,
);

void main() {
  final today = DateTime(2026, 11, 29, 20, 15);

  test('no session today: zero and zero', () {
    expect(TodayFocus.from(const [], today).minutes, 0);
    final yesterday = _session(DateTime(2026, 11, 28, 22), seconds: 3000, distractions: 4);
    final stats = TodayFocus.from([yesterday], today);
    expect(stats.minutes, 0);
    expect(stats.distractions, 0);
  });

  test('sums whole minutes and distractions of the sessions that started today', () {
    final stats = TodayFocus.from([
      _session(DateTime(2026, 11, 29, 7), seconds: 25 * 60, distractions: 1),
      _session(DateTime(2026, 11, 29, 19, 30), seconds: 10 * 60 + 59, distractions: 2),
      _session(DateTime(2026, 11, 30, 0, 5), seconds: 600, distractions: 9),
    ], today);
    expect(stats.minutes, 35, reason: '1500 + 659 seconds is 35 whole minutes');
    expect(stats.distractions, 3);
  });

  test('a session that started just before midnight counts for that day', () {
    final late = _session(DateTime(2026, 11, 29, 23, 50), seconds: 1200);
    expect(TodayFocus.from([late], today).minutes, 20);
    expect(TodayFocus.from([late], DateTime(2026, 11, 30, 8)).minutes, 0);
  });
}
