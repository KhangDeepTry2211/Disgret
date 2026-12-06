// 3.5 Dizzy's daily start nudges (spec 037, ADR-0022): one test per rule.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/l10n/diji_copy.dart';
import 'package:focus_app/services/diji_config.dart';
import 'package:focus_app/services/diji_daily_plan.dart';

const _on = DijiSettings(dailyStart: true, sendMinute: 7 * 60 + 30);
// Saturday 5 Dec 2026, 06:00: before the send time.
final _now = DateTime(2026, 12, 5, 6);

List<DijiDailyNudge> _plan({
  DijiSettings settings = _on,
  DateTime? now,
  Map<String, DijiDayTasks> tasks = const {},
  List<DateTime> goals = const [],
  bool breakRunning = false,
}) => DijiDailyPlan.plan(
  settings: settings,
  now: now ?? _now,
  tasksByDay: tasks,
  goalDates: goals,
  breakRunning: breakRunning,
);

const _three = DijiDayTasks(tasks: 3);

void main() {
  test('off by default and with no send time nothing is planned', () {
    expect(_plan(settings: const DijiSettings()), isEmpty);
    expect(_plan(settings: const DijiSettings(dailyStart: true)), isEmpty);
    expect(DijiDailyPlan.needsSendTime(const DijiSettings(dailyStart: true)), isTrue);
    expect(DijiDailyPlan.needsSendTime(_on), isFalse);
    expect(DijiDailyPlan.needsSendTime(const DijiSettings()), isFalse);
  });

  test('a morning nudge at the send time for each of the next three days, no more', () {
    final plan = _plan(tasks: {'2026-12-05': _three, '2026-12-06': _three, '2026-12-07': _three});
    final mornings = plan.where((n) => n.situation == DijiSituation.morningTasks).toList();
    expect(mornings.map((n) => n.at), [
      DateTime(2026, 12, 5, 7, 30),
      DateTime(2026, 12, 6, 7, 30),
      DateTime(2026, 12, 7, 7, 30),
    ]);
    expect(plan.every((n) => n.at.isBefore(DateTime(2026, 12, 8))), isTrue);
  });

  test(
    'stops by itself: the horizon is three days, so after three absent days nothing is left',
    () {
      expect(DijiConfig.dailyHorizonDays, 3);
      final plan = _plan(tasks: {'2026-12-05': _three});
      expect(plan.map((n) => n.day).toSet().length, lessThanOrEqualTo(3));
      // Opened again four days later, the plan restarts from that day.
      final later = _plan(now: DateTime(2026, 12, 9, 6));
      expect(later.first.day, '2026-12-09');
    },
  );

  test('at most two a day: morning plus a follow-up 60 minutes later when nothing is ticked', () {
    final plan = _plan(tasks: {'2026-12-05': _three});
    final today = plan.where((n) => n.day == '2026-12-05').toList();
    expect(today.map((n) => n.situation), [DijiSituation.morningTasks, DijiSituation.followUp]);
    expect(today[1].at.difference(today[0].at), const Duration(minutes: 60));
    expect(today[1].slots.left, 3);
    for (final day in plan.map((n) => n.day).toSet()) {
      expect(plan.where((n) => n.day == day).length, lessThanOrEqualTo(DijiConfig.maxDailyPerDay));
    }
  });

  test('the text depends on the tasks: none, some ticked, not ticked', () {
    expect(_plan().first.situation, DijiSituation.noTasks);
    expect(
      _plan(tasks: {'2026-12-05': const DijiDayTasks(tasks: 3, done: 1)}).first.situation,
      DijiSituation.morningDone,
    );
    expect(_plan(tasks: {'2026-12-05': _three}).first.slots.tasks, 3);
  });

  test('no tasks: only the morning nudge, nothing to follow up', () {
    expect(_plan().where((n) => n.day == '2026-12-05'), hasLength(1));
  });

  test('some tasks ticked: no follow-up', () {
    final plan = _plan(tasks: {'2026-12-05': const DijiDayTasks(tasks: 3, done: 1)});
    expect(plan.where((n) => n.day == '2026-12-05'), hasLength(1));
  });

  test('every task of the day ticked: silent for that day', () {
    final plan = _plan(tasks: {'2026-12-05': const DijiDayTasks(tasks: 2, done: 2)});
    expect(plan.where((n) => n.day == '2026-12-05'), isEmpty);
    expect(plan.where((n) => n.day == '2026-12-06'), isNotEmpty);
  });

  test('re-planning after a tick drops the follow-up', () {
    final before = _plan(tasks: {'2026-12-05': _three});
    final after = _plan(tasks: {'2026-12-05': const DijiDayTasks(tasks: 3, done: 3)});
    expect(before.where((n) => n.day == '2026-12-05'), hasLength(2));
    expect(after.where((n) => n.day == '2026-12-05'), isEmpty);
  });

  test('a goal within 14 days: an evening nudge replaces the follow-up and the plan reminder', () {
    final goal = DateTime(2026, 12, 17);
    final plan = _plan(tasks: {'2026-12-05': _three}, goals: [goal]);
    final today = plan.where((n) => n.day == '2026-12-05').toList();
    expect(today.map((n) => n.situation), [DijiSituation.morningTasks, DijiSituation.evening]);
    expect(today.last.at, DateTime(2026, 12, 5, 19));
    expect(today.last.slots.days, 12);
    expect(DijiDailyPlan.daysWithEvening(plan), contains('2026-12-05'));
    expect(plan.where((n) => n.situation == DijiSituation.followUp), isEmpty);
  });

  test('a goal further than 14 days or already past does not count', () {
    expect(
      _plan(tasks: {'2026-12-05': _three}, goals: [DateTime(2026, 12, 25)]).any((n) => n.evening),
      isFalse,
    );
    expect(
      _plan(tasks: {'2026-12-05': _three}, goals: [DateTime(2026, 12, 1)]).any((n) => n.evening),
      isFalse,
    );
    expect(DijiConfig.goalWindowDays, 14);
  });

  test('the evening nudge is never closer than an hour to a morning one sent at 19:00', () {
    final evening = _on.copyWith(sendMinute: 19 * 60);
    final plan = _plan(
      settings: evening,
      tasks: {'2026-12-05': _three},
      goals: [DateTime(2026, 12, 10)],
    );
    final today = plan.where((n) => n.day == '2026-12-05').toList();
    expect(today[1].at.difference(today[0].at), const Duration(minutes: 60));
  });

  test('quiet hours 22:00 to 07:00 drop a nudge', () {
    final late = _on.copyWith(sendMinute: 21 * 60 + 30);
    final today = _plan(
      settings: late,
      tasks: {'2026-12-05': _three},
    ).where((n) => n.day == '2026-12-05').toList();
    // 21:30 is fine, the follow-up at 22:30 is quiet.
    expect(today.map((n) => n.situation), [DijiSituation.morningTasks]);
    // A send time inside the quiet hours (06:00) plans nothing.
    expect(_plan(settings: _on.copyWith(sendMinute: 6 * 60)), isEmpty);
  });

  test('muted day, sleeping day and a running break give nothing for that day', () {
    final muted = _on.copyWith(mutedOn: '2026-12-05');
    expect(_plan(settings: muted).where((n) => n.day == '2026-12-05'), isEmpty);
    expect(_plan(settings: muted).where((n) => n.day == '2026-12-06'), isNotEmpty);
    final asleep = _on.copyWith(sleptOn: '2026-12-05');
    expect(_plan(settings: asleep).where((n) => n.day == '2026-12-05'), isEmpty);
    expect(_plan(breakRunning: true).where((n) => n.day == '2026-12-05'), isEmpty);
    expect(_plan(breakRunning: true).where((n) => n.day == '2026-12-06'), isNotEmpty);
  });

  test('Dizzy switched off gives nothing', () {
    expect(_plan(settings: _on.copyWith(enabled: false)), isEmpty);
  });

  test('a time already past is not planned', () {
    final plan = _plan(now: DateTime(2026, 12, 5, 9), tasks: {'2026-12-05': _three});
    expect(plan.where((n) => n.day == '2026-12-05'), isEmpty);
  });

  test('three swipes in a row: one a day for a week, then back to two', () {
    expect(DijiDailyPlan.dailyBackOff(2), isFalse);
    expect(DijiDailyPlan.dailyBackOff(3), isTrue);
    expect(DijiDailyPlan.lessUntilFor(DateTime(2026, 12, 5)), '2026-12-12');
    final less = _on.copyWith(lessUntil: '2026-12-06');
    final plan = _plan(
      settings: less,
      tasks: {'2026-12-05': _three, '2026-12-06': _three, '2026-12-07': _three},
    );
    expect(plan.where((n) => n.day == '2026-12-05'), hasLength(1));
    expect(plan.where((n) => n.day == '2026-12-06'), hasLength(1));
    expect(plan.where((n) => n.day == '2026-12-07'), hasLength(2));
  });

  test('ids stay inside the part B range and are unique', () {
    final plan = _plan(tasks: {'2026-12-05': _three, '2026-12-06': _three, '2026-12-07': _three});
    final ids = plan.map((n) => n.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      expect(id, inInclusiveRange(DijiConfig.dailyFirstId, DijiConfig.dailyLastId));
    }
  });
}
