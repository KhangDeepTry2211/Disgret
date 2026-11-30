// 3.5 Reminders before a date (spec 033 FR-005): three days ahead, one a day, never in the quiet
// hours or at night, and off when the student turns them off.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/services/plan_reminders.dart';

void main() {
  final now = DateTime(2026, 9, 7, 15);

  Term term({List<Subject>? subjects}) => Term(
    id: 't1',
    level: StudyLevel.university,
    createdAt: DateTime(2026, 9, 7),
    start: DateTime(2026, 9, 7),
    end: DateTime(2027, 1, 10),
    midtermDate: DateTime(2026, 11, 2),
    finalDate: DateTime(2027, 1, 4),
    subjects:
        subjects ??
        [
          Subject(
            id: 's1',
            name: 'Toán',
            previous: 60,
            target: 70,
            projectDate: DateTime(2026, 12, 1),
          ),
          const Subject(id: 's2', name: 'Lý', previous: 60, target: 70),
        ],
  );

  Milestone milestone(DateTime due, {DateTime? achievedAt}) => Milestone(
    id: 'm1',
    title: 'Chạy 5 km',
    due: due,
    createdAt: DateTime(2026, 9, 1),
    achievedAt: achievedAt,
  );

  List<PlanReminder> plan({
    List<Term>? terms,
    List<Milestone> milestones = const [],
    DijiSettings settings = const DijiSettings(),
    DateTime? at,
  }) => PlanReminders.plan(
    terms: terms ?? [term()],
    milestones: milestones,
    settings: settings,
    now: at ?? now,
  );

  test('three days ahead at 18:00, with everything of one day in one reminder', () {
    final reminders = plan();

    expect(reminders.map((r) => r.at), [
      DateTime(2026, 10, 30, 18),
      DateTime(2026, 11, 28, 18),
      DateTime(2027, 1, 1, 18),
    ]);
    expect(reminders.first.body, contains('thi giữa kỳ Toán, thi giữa kỳ Lý'));
    expect(reminders[1].body, contains('hạn nộp bài Toán'));
  });

  test('a milestone on the same day joins the same reminder', () {
    final reminders = plan(milestones: [milestone(DateTime(2026, 11, 2))]);

    expect(reminders, hasLength(3));
    expect(reminders.first.body, contains('Chạy 5 km'));
  });

  test('what is done is not announced', () {
    final done = term(
      subjects: [
        Subject(
          id: 's1',
          name: 'Toán',
          previous: 60,
          target: 70,
          projectDate: DateTime(2026, 12, 1),
          projectDoneAt: DateTime(2026, 11, 30),
          midScore: 70,
        ),
        const Subject(id: 's2', name: 'Lý', previous: 60, target: 70, finalScore: 80),
      ],
    );

    final reminders = plan(
      terms: [done],
      milestones: [milestone(DateTime(2026, 12, 20), achievedAt: DateTime(2026, 9, 6))],
    );

    expect(reminders.single.at, DateTime(2027, 1, 1, 18));
    expect(reminders.single.body, isNot(contains('Lý')));
  });

  test('past times are skipped', () {
    expect(plan(at: DateTime(2026, 10, 30, 18)).first.at, DateTime(2026, 11, 28, 18));
  });

  test('quiet hours move it to another daytime hour, never into the night', () {
    const quiet = DijiSettings(quietStart: 17 * 60, quietEnd: 7 * 60);
    expect(plan(settings: quiet).first.at, DateTime(2026, 10, 30, 16));

    // Everything from 07:00 to 20:59 quiet: nothing is sent.
    const allDay = DijiSettings(quietStart: 7 * 60, quietEnd: 21 * 60);
    expect(plan(settings: allDay), isEmpty);

    for (final reminder in plan(settings: const DijiSettings(quietStart: 0, quietEnd: 0))) {
      expect(reminder.at.hour, inInclusiveRange(7, 20));
    }
  });

  test('off when Diji or the date reminders are off', () {
    expect(plan(settings: const DijiSettings(enabled: false)), isEmpty);
    expect(plan(settings: const DijiSettings(planReminders: false)), isEmpty);
  });

  test('ids stay inside their range', () {
    expect(PlanReminders.owns(8000), isTrue);
    expect(PlanReminders.owns(8099), isTrue);
    expect(PlanReminders.owns(8100), isFalse);
    expect(PlanReminders.owns(7001), isFalse);
  });
}
