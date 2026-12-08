// 5.4 Pure rules behind the web screens (spec 038 phase 2).
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/habit_log.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/web/data/web_away_log.dart';
import 'package:focus_app/web/data/web_dates.dart';
import 'package:focus_app/web/data/web_notebook.dart';
import 'package:focus_app/web/data/web_shop.dart';
import 'package:focus_app/web/data/web_stats.dart';

Session session(DateTime start, {int minutes = 30, int away = 0, int leaves = 0, int? rating}) =>
    Session(
      id: start.toIso8601String(),
      habitId: 'h',
      start: start,
      plannedMinutes: minutes,
      focusedSeconds: minutes * 60,
      distractionCount: leaves,
      awaySeconds: away,
      selfRating: rating,
    );

void main() {
  group('WebDates', () {
    test('the week runs Monday to Sunday', () {
      final sunday = DateTime(2026, 12, 6);
      expect(WebDates.weekStart(sunday), DateTime(2026, 11, 30));
      expect(WebDates.weekDays(sunday).last, sunday);
      expect(WebDates.shortWeekday(sunday), 'CN');
    });

    test('Vietnamese date, score and minutes', () {
      expect(WebDates.longDate(DateTime(2026, 12, 6)), 'Chủ nhật, 6 tháng 12');
      expect(WebDates.score(70), '7,0');
      expect(WebDates.score(85), '8,5');
      expect(WebDates.minutes(32), '32 phút');
      expect(WebDates.isoWeek(DateTime(2026, 1, 1)), 1);
    });
  });

  group('WebWindowStats', () {
    final from = DateTime(2026, 11, 30);
    final to = DateTime(2026, 12, 6);

    test('sums only the sessions inside the window', () {
      final stats = WebWindowStats.of(
        [
          session(DateTime(2026, 12, 1, 9), minutes: 30),
          session(DateTime(2026, 12, 2, 9), minutes: 20),
          session(DateTime(2026, 11, 20, 9), minutes: 99),
        ],
        from,
        to,
      );
      expect(stats.sessionCount, 2);
      expect(stats.focusedMinutes, 50);
      expect(stats.enough, isFalse);
    });

    test('real focus share needs three sessions, then is visible time over session time', () {
      final one = WebWindowStats.of([session(DateTime(2026, 12, 1, 9))], from, to);
      expect(one.realFocusShare, isNull);
      final three = WebWindowStats.of(
        [for (var i = 1; i <= 3; i++) session(DateTime(2026, 12, i, 9))],
        from,
        to,
      );
      expect(three.realFocusShare, 1.0);
    });

    test('leaves and choices come from the away log: only absences past the grace period', () {
      final sessions = [for (var i = 1; i <= 3; i++) session(DateTime(2026, 12, i, 9))];
      AwayEntry entry(String sessionId, int seconds, [AwayAction? action]) => AwayEntry(
        id: '$sessionId-$seconds',
        sessionId: sessionId,
        leftAt: sessions.first.start,
        seconds: seconds,
        level: awayLevelOf(Duration(seconds: seconds)),
        action: action,
      );
      final stats = WebWindowStats.of(
        sessions,
        from,
        to,
        away: [
          entry(sessions[0].id, 15),
          entry(sessions[0].id, 40, AwayAction.study),
          entry(sessions[1].id, 80, AwayAction.reel),
          entry('not saved', 90, AwayAction.study),
        ],
      );
      expect(stats.leaves, 2);
      expect(stats.chose(AwayAction.study), 1);
      expect(stats.chose(AwayAction.reel), 1);
      expect(stats.averageAway, const Duration(seconds: 60));
      final hours = (stats.focusedSeconds + stats.awaySeconds) / 3600;
      expect(stats.awayPerHour, closeTo(2 / hours, 1e-9));
    });
  });

  group('WebRemarks', () {
    test('says there is not enough data under three sessions', () {
      final remark = WebRemarks.of([
        session(DateTime(2026, 12, 1, 9)),
        session(DateTime(2026, 12, 2, 9)),
      ]);
      expect(remark.enough, isFalse);
      expect(remark.title, contains('Chưa đủ dữ liệu'));
    });

    test('with three sessions it gives a remark', () {
      final remark = WebRemarks.of([
        for (var i = 1; i <= 3; i++) session(DateTime(2026, 12, i, 9)),
      ]);
      expect(remark.enough, isTrue);
    });
  });

  group('WebHeat', () {
    test('marks the slot and weekday with the most focus as best', () {
      final days = WebDates.weekDays(DateTime(2026, 12, 6));
      final heat = WebHeat.of([
        session(DateTime(2026, 12, 1, 9), minutes: 60),
        session(DateTime(2026, 12, 2, 20), minutes: 10),
      ], days);
      expect(heat.bestDay, DateTime(2026, 12, 1));
      expect(heat.levels.expand((row) => row).reduce((a, b) => a > b ? a : b), 3);
    });
  });

  group('WebNotebook', () {
    final month = DateTime(2026, 12);
    final today = DateTime(2026, 12, 6);
    final habit = Habit(
      id: 'h',
      goalId: 'g',
      name: 'Toán',
      minMinutesPerDay: 25,
      startDate: DateTime(2026, 12),
    );

    test('a ticked day is done, an untouched past day is missed, today is pending', () {
      final rows = WebNotebook.rows(
        habits: [habit],
        logs: [
          HabitLog(
            id: 'l',
            habitId: 'h',
            date: DateTime(2026, 12, 2),
            source: HabitLogSource.manual,
            minutes: 25,
          ),
        ],
        month: month,
        today: today,
      );
      expect(rows.single.cells.length, 31);
      expect(rows.single.cells[1], NotebookCell.done);
      expect(rows.single.cells[2], NotebookCell.missed);
      expect(rows.single.cells[5], NotebookCell.pending); // today
      expect(rows.single.cells[20], NotebookCell.none); // still to come
    });

    HabitLog mark(int day, HabitLogSource source) => HabitLog(
      id: '$source$day',
      habitId: 'h',
      date: DateTime(2026, 12, day),
      source: source,
      minutes: source == HabitLogSource.freeze ? 0 : 25,
    );

    test('one leave day a week is drawn apart and leaves "Xong n/m"', () {
      // Tuesday and Thursday of one week: only the first leave day counts.
      final row = WebNotebook.rows(
        habits: [habit],
        logs: [mark(1, HabitLogSource.freeze), mark(3, HabitLogSource.freeze)],
        month: month,
        today: today,
      ).single;
      expect(row.cells[0], NotebookCell.rest);
      expect(row.cells[2], NotebookCell.missed);
      expect((row.done, row.of), (0, 5));
    });

    test('only today and yesterday take ticks, also across months', () {
      expect(WebNotebook.canTickDay(today, today), isTrue);
      expect(WebNotebook.canTickDay(DateTime(2026, 12, 5), today), isTrue);
      expect(WebNotebook.canTickDay(DateTime(2026, 12, 4), today), isFalse);
      expect(WebNotebook.canTickDay(DateTime(2026, 12, 7), today), isFalse);
      expect(WebNotebook.canTickDay(DateTime(2026, 11, 30), DateTime(2026, 12)), isTrue);
    });

    test('the first month is the earliest with anything', () {
      final first = WebNotebook.firstMonth(
        habits: [habit],
        logs: const [],
        sessions: [session(DateTime(2026, 10, 30, 9))],
        today: today,
      );
      expect(first, DateTime(2026, 10));
      expect(
        WebNotebook.firstMonth(habits: const [], logs: const [], sessions: const [], today: today),
        month,
      );
    });

    test('minutes per day and days that reached the 60-minute goal', () {
      final minutes = WebNotebook.minutesPerDay([
        session(DateTime(2026, 12, 1, 9), minutes: 40),
        session(DateTime(2026, 12, 1, 15), minutes: 30),
        session(DateTime(2026, 12, 2, 9), minutes: 20),
      ], month);
      expect(minutes[0], 70);
      expect(WebNotebook.goalDays(minutes, month, today), 1);
    });

    test('feeling is the mean of ratings, null without any', () {
      final feeling = WebNotebook.feelingPerDay([
        session(DateTime(2026, 12, 1, 9), rating: 4),
        session(DateTime(2026, 12, 1, 15), rating: 2),
        session(DateTime(2026, 12, 2, 9)),
      ], month);
      expect(feeling[0], 3.0);
      expect(feeling[1], isNull);
    });
  });

  group('WebShop.stateOf', () {
    ShopState state(CornerLock lock, {bool inUse = false, int balance = 0}) => WebShop.stateOf(
      lock: lock,
      unlock: const Unlock.pearls(100),
      inUse: inUse,
      balance: balance,
    );

    test('every lock maps to the right button', () {
      expect(state(CornerLock.none, inUse: true), ShopState.inUse);
      expect(state(CornerLock.none), ShopState.usable);
      expect(state(CornerLock.pearls, balance: 100), ShopState.canBuy);
      expect(state(CornerLock.pearls, balance: 99), ShopState.tooExpensive);
      expect(state(CornerLock.streak), ShopState.lockedStreak);
    });

    test('missing pearls', () {
      expect(WebShop.missing(const Unlock.pearls(100), 30), 70);
      expect(WebShop.missing(const Unlock.pearls(100), 130), 0);
    });
  });
}
