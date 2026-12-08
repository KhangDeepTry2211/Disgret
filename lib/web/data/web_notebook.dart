// 5.4 Sổ theo dõi (spec 038 FR-012): a monthly grid of habits by day, filled automatically from
// the ticks, plus minutes per day and the feeling after each session. Pure functions over the
// stored habits, logs and sessions; tests in test/web/web_data_test.dart.
import '../../data/date_utils.dart';
import '../../data/habit_science.dart';
import '../../data/models/habit.dart';
import '../../data/models/habit_log.dart';
import '../../data/models/session.dart';

/// Minutes a day the chart "Phút tập trung mỗi ngày" aims for when the student set none.
const int webDailyGoalMinutes = 60;

enum NotebookCell {
  /// Done, on a scheduled day.
  done,

  /// Scheduled in the past and not done.
  missed,

  /// Scheduled today and not done yet.
  pending,

  /// A leave day (nghỉ phép) the streak rules accept: neither done nor missed.
  rest,

  /// Not scheduled, or still to come.
  none,
}

class NotebookRow {
  const NotebookRow({
    required this.habit,
    required this.cells,
    required this.done,
    required this.of,
    this.focusDone = const {},
  });

  final Habit habit;

  /// One entry per day of the month.
  final List<NotebookCell> cells;

  /// "Xong n/m": days done, and days that were scheduled up to and including today, leave days
  /// left out.
  final int done;
  final int of;

  /// Days of the month whose Focus minutes alone complete them, so a tick cannot be taken back.
  final Set<int> focusDone;
}

abstract final class WebNotebook {
  static int daysIn(DateTime month) => DateTime(month.year, month.month + 1, 0).day;

  /// The grid takes ticks for today and yesterday only.
  static bool canTickDay(DateTime day, DateTime today) {
    final target = dateOnly(day);
    final now = dateOnly(today);
    return target == now || target == addDays(now, -1);
  }

  /// The earliest month with anything to show; never later than the month of [today].
  static DateTime firstMonth({
    required Iterable<Habit> habits,
    required Iterable<HabitLog> logs,
    required Iterable<Session> sessions,
    required DateTime today,
  }) {
    var first = dateOnly(today);
    final days = [
      for (final habit in habits)
        if (!habit.archived) ?habit.startDate,
      for (final log in logs) log.date,
      for (final session in sessions) session.start,
    ];
    for (final day in days) {
      if (day.isBefore(first)) first = day;
    }
    return DateTime(first.year, first.month);
  }

  static List<NotebookRow> rows({
    required List<Habit> habits,
    required Iterable<HabitLog> logs,
    required DateTime month,
    required DateTime today,
  }) {
    final now = dateOnly(today);
    final days = daysIn(month);
    final rows = <NotebookRow>[];
    for (final habit in habits) {
      if (habit.archived) continue;
      // The phone's rules: done days, and at most one accepted leave day a week.
      final history = HabitHistory.of(habit, logs);
      final cells = <NotebookCell>[];
      final focusDone = <int>{};
      var done = 0;
      var of = 0;
      var any = false;
      for (var d = 1; d <= days; d++) {
        final day = DateTime(month.year, month.month, d);
        if (day.isAfter(now) || !history.isScheduled(day)) {
          cells.add(NotebookCell.none);
          continue;
        }
        any = true;
        if (history.isFreeze(day)) {
          cells.add(NotebookCell.rest);
          continue;
        }
        of++;
        if ((history.focusMinutes[day] ?? 0) >= habit.minMinutesPerDay) focusDone.add(d);
        if (history.isDone(day)) {
          done++;
          cells.add(NotebookCell.done);
        } else {
          cells.add(day == now ? NotebookCell.pending : NotebookCell.missed);
        }
      }
      if (any) {
        rows.add(NotebookRow(habit: habit, cells: cells, done: done, of: of, focusDone: focusDone));
      }
    }
    return rows;
  }

  /// Minutes focused on each day of [month].
  static List<int> minutesPerDay(Iterable<Session> sessions, DateTime month) {
    final seconds = List<int>.filled(daysIn(month), 0);
    for (final s in sessions) {
      final day = dateOnly(s.start);
      if (day.year == month.year && day.month == month.month) {
        seconds[day.day - 1] += s.focusedSeconds;
      }
    }
    return [for (final s in seconds) s ~/ 60];
  }

  /// Days up to and including [today] that reached [goal] minutes.
  static int goalDays(
    List<int> minutes,
    DateTime month,
    DateTime today, {
    int goal = webDailyGoalMinutes,
  }) {
    final now = dateOnly(today);
    var count = 0;
    for (var d = 1; d <= minutes.length; d++) {
      final day = DateTime(month.year, month.month, d);
      if (!day.isAfter(now) && minutes[d - 1] >= goal) count++;
    }
    return count;
  }

  /// The mean of the stars (1 to 5) students gave after sessions, per day; null with no rating.
  static List<double?> feelingPerDay(Iterable<Session> sessions, DateTime month) {
    final sums = List<int>.filled(daysIn(month), 0);
    final counts = List<int>.filled(daysIn(month), 0);
    for (final s in sessions) {
      final day = dateOnly(s.start);
      final rating = s.selfRating;
      if (rating == null || day.year != month.year || day.month != month.month) continue;
      sums[day.day - 1] += rating;
      counts[day.day - 1]++;
    }
    return [for (var i = 0; i < sums.length; i++) counts[i] == 0 ? null : sums[i] / counts[i]];
  }

  /// Sessions of each day, to tell a day not studied from a day not rated.
  static List<int> sessionsPerDay(Iterable<Session> sessions, DateTime month) {
    final counts = List<int>.filled(daysIn(month), 0);
    for (final s in sessions) {
      final day = dateOnly(s.start);
      if (day.year == month.year && day.month == month.month) counts[day.day - 1]++;
    }
    return counts;
  }

  /// Times the student left during the sessions of each day, for the note on the lowest feeling.
  static List<int> leavesPerDay(Iterable<Session> sessions, DateTime month) {
    final leaves = List<int>.filled(daysIn(month), 0);
    for (final s in sessions) {
      final day = dateOnly(s.start);
      if (day.year == month.year && day.month == month.month) {
        leaves[day.day - 1] += s.distractionCount;
      }
    }
    return leaves;
  }
}
