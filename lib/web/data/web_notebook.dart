// 5.4 Sổ theo dõi (spec 038 FR-012): a monthly grid of habits by day, filled automatically from
// the ticks, plus minutes per day and the feeling after each session. Pure functions over the
// stored habits, logs and sessions; tests in test/web/web_data_test.dart.
import '../../data/date_utils.dart';
import '../../data/habit_progress.dart';
import '../../data/habit_schedule.dart';
import '../../data/models/habit.dart';
import '../../data/models/habit_log.dart';
import '../../data/models/session.dart';

/// Minutes a day the student aims for in the chart "Phút tập trung mỗi ngày".
const int webDailyGoalMinutes = 60;

enum NotebookCell {
  /// Scheduled and done.
  done,

  /// Scheduled in the past and not done.
  missed,

  /// Scheduled today and not done yet.
  pending,

  /// Not scheduled, or still to come.
  none,
}

class NotebookRow {
  const NotebookRow({
    required this.habit,
    required this.cells,
    required this.done,
    required this.of,
  });

  final Habit habit;

  /// One entry per day of the month.
  final List<NotebookCell> cells;

  /// "Xong n/m": days done, and days that were scheduled up to and including today.
  final int done;
  final int of;
}

abstract final class WebNotebook {
  static int daysIn(DateTime month) => DateTime(month.year, month.month + 1, 0).day;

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
      final cells = <NotebookCell>[];
      var done = 0;
      var of = 0;
      var any = false;
      for (var d = 1; d <= days; d++) {
        final day = DateTime(month.year, month.month, d);
        if (day.isAfter(now) || !HabitSchedule.isScheduledOn(habit, day)) {
          cells.add(NotebookCell.none);
          continue;
        }
        any = true;
        of++;
        if (HabitProgress.isDone(habit, day, logs)) {
          done++;
          cells.add(NotebookCell.done);
        } else {
          cells.add(day == now ? NotebookCell.pending : NotebookCell.missed);
        }
      }
      if (any) rows.add(NotebookRow(habit: habit, cells: cells, done: done, of: of));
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

  /// Days up to and including [today] that reached the goal.
  static int goalDays(List<int> minutes, DateTime month, DateTime today) {
    final now = dateOnly(today);
    var count = 0;
    for (var d = 1; d <= minutes.length; d++) {
      final day = DateTime(month.year, month.month, d);
      if (!day.isAfter(now) && minutes[d - 1] >= webDailyGoalMinutes) count++;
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
