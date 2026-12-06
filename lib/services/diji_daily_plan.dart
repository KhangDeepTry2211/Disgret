// 3.5 Dizzy's daily start nudges (spec 037, ADR-0022): which notifications to plan for the next
// three days, as a pure function. Tests: test/diji_daily_plan_test.dart.
import '../data/models/diji_settings.dart';
import '../l10n/diji_copy.dart';
import 'diji_config.dart';
import 'diji_rules.dart';

/// What the habit tracker says about one day: how many tasks, how many ticked. No names.
class DijiDayTasks {
  const DijiDayTasks({this.tasks = 0, this.done = 0});

  final int tasks;
  final int done;

  bool get allDone => tasks > 0 && done >= tasks;
  int get left => tasks > done ? tasks - done : 0;
}

/// One planned start nudge.
class DijiDailyNudge {
  const DijiDailyNudge({
    required this.id,
    required this.at,
    required this.day,
    required this.situation,
    required this.slots,
    required this.evening,
  });

  final int id;
  final DateTime at;

  /// The day it is for, `yyyy-MM-dd`.
  final String day;
  final DijiSituation situation;
  final DijiSlots slots;

  /// The evening nudge near a goal: it replaces the follow-up and the plan reminder of that day.
  final bool evening;
}

class DijiDailyPlan {
  DijiDailyPlan._();

  /// Part B is on but Dizzy does not know when to send: ask once on Hôm nay.
  static bool needsSendTime(DijiSettings settings) =>
      settings.enabled && settings.dailyStart && settings.sendMinute == null;

  /// Three swipes away in a row: one a day for a week.
  static bool dailyBackOff(int swipesInARow) => swipesInARow >= DijiConfig.dailySwipeLimit;

  /// The last day of the one-a-day week that starts on [today].
  static String lessUntilFor(DateTime today) =>
      DijiRules.dayOf(DateTime(today.year, today.month, today.day + DijiConfig.lessDays));

  /// The plan from [now] for today and the two days after it. [tasksByDay] has the counts of each
  /// day by `yyyy-MM-dd` (a missing day has none); [goalDates] are the dates of the semester goals
  /// (spec 033); [breakRunning] is an intentional break running now (it silences today only).
  static List<DijiDailyNudge> plan({
    required DijiSettings settings,
    required DateTime now,
    required Map<String, DijiDayTasks> tasksByDay,
    List<DateTime> goalDates = const [],
    bool breakRunning = false,
  }) {
    final send = settings.sendMinute;
    if (!settings.enabled || !settings.dailyStart || send == null) return const [];
    final today = DateTime(now.year, now.month, now.day);
    final nudges = <DijiDailyNudge>[];
    for (var i = 0; i < DijiConfig.dailyHorizonDays; i++) {
      final date = DateTime(today.year, today.month, today.day + i);
      final day = DijiRules.dayOf(date);
      if (settings.mutedOn == day || settings.sleptOn == day) continue;
      if (i == 0 && breakRunning) continue;
      final data = tasksByDay[day] ?? const DijiDayTasks();
      if (data.allDone) continue;

      final oneADay = settings.lessUntil != null && day.compareTo(settings.lessUntil!) <= 0;
      final dayNudges = <DijiDailyNudge>[];

      bool usable(DateTime at) => at.isAfter(now) && !DijiRules.isQuiet(settings, at);

      final morning = date.add(Duration(minutes: send));
      if (usable(morning)) {
        dayNudges.add(
          DijiDailyNudge(
            id: DijiConfig.dailyFirstId + i * DijiConfig.maxDailyPerDay,
            at: morning,
            day: day,
            situation: data.tasks == 0
                ? DijiSituation.noTasks
                : data.done > 0
                ? DijiSituation.morningDone
                : DijiSituation.morningTasks,
            slots: DijiSlots(tasks: data.tasks, done: data.done, left: data.left),
            evening: false,
          ),
        );
      }

      final daysLeft = _daysToNearestGoal(date, goalDates);
      // A one-a-day week keeps the first nudge only.
      if (!oneADay && data.tasks > 0) {
        if (daysLeft != null) {
          // Near a goal: one evening nudge instead of the follow-up, never closer than the
          // follow-up gap to the first one.
          var at = date.add(const Duration(minutes: DijiConfig.eveningMinute));
          final earliest = morning.add(DijiConfig.followUp);
          if (at.isBefore(earliest)) at = earliest;
          if (usable(at)) {
            dayNudges.add(
              DijiDailyNudge(
                id: DijiConfig.dailyFirstId + i * DijiConfig.maxDailyPerDay + 1,
                at: at,
                day: day,
                situation: DijiSituation.evening,
                slots: DijiSlots(
                  tasks: data.tasks,
                  done: data.done,
                  left: data.left,
                  days: daysLeft,
                ),
                evening: true,
              ),
            );
          }
        } else if (data.done == 0) {
          final at = morning.add(DijiConfig.followUp);
          if (usable(at)) {
            dayNudges.add(
              DijiDailyNudge(
                id: DijiConfig.dailyFirstId + i * DijiConfig.maxDailyPerDay + 1,
                at: at,
                day: day,
                situation: DijiSituation.followUp,
                slots: DijiSlots(tasks: data.tasks, done: data.done, left: data.left),
                evening: false,
              ),
            );
          }
        }
      }
      nudges.addAll(dayNudges.take(DijiConfig.maxDailyPerDay));
    }
    return nudges;
  }

  /// Days from [date] to the nearest goal that is today or later and within
  /// [DijiConfig.goalWindowDays]; null when none.
  static int? _daysToNearestGoal(DateTime date, List<DateTime> goalDates) {
    int? best;
    for (final goal in goalDates) {
      final days = DateTime(goal.year, goal.month, goal.day).difference(date).inDays;
      if (days < 0 || days > DijiConfig.goalWindowDays) continue;
      if (best == null || days < best) best = days;
    }
    return best;
  }

  /// The days on which an evening nudge replaces the plan reminder of spec 033.
  static Set<String> daysWithEvening(List<DijiDailyNudge> plan) => {
    for (final nudge in plan)
      if (nudge.evening) nudge.day,
  };
}
