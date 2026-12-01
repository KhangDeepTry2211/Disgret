// 5.4 Rewards of ADR-0018 (spec 033 FR-002, SC-002): amounts, no double count, caps, the three-day
// wait and that nothing earned can be removed.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/goal_rewards.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/term.dart';

void main() {
  final start = DateTime(2026, 9, 7); // a Monday
  final mid = DateTime(2026, 10, 18);
  final last = DateTime(2026, 12, 20);
  final after = DateTime(2027, 1, 15);

  Subject subject(String id, {int? midScore, int? finalScore, int target = 75, String? habit}) =>
      Subject(
        id: id,
        name: id,
        previous: 68,
        target: target,
        habitId: habit,
        midScore: midScore,
        midAt: midScore == null ? null : mid,
        finalScore: finalScore,
        finalAt: finalScore == null ? null : last,
      );

  Term term(List<Subject> subjects) => Term(
    id: 't1',
    level: StudyLevel.university,
    createdAt: start,
    start: start,
    end: DateTime(2027, 1, 10),
    midtermDate: mid,
    finalDate: last,
    subjects: subjects,
  );

  /// A 30-minute session every day from [start] to the final exam.
  final everyDay = [
    for (var day = start; !day.isAfter(last); day = DateTime(day.year, day.month, day.day + 1))
      Session(
        id: day.toIso8601String(),
        habitId: 'h1',
        start: day.add(const Duration(hours: 19)),
        plannedMinutes: 30,
        focusedSeconds: 1800,
        distractionCount: 0,
      ),
  ];

  int total(List<Term> terms, {List<Milestone> milestones = const [], List<Session>? sessions}) =>
      GoalRewards.total(
        terms: terms,
        milestones: milestones,
        sessions: sessions ?? const [],
        today: after,
      );

  group('a subject', () {
    test('reached 30, within 0.5: 15, further: nothing', () {
      expect(GoalRewards.forGoal(score: 75, target: 75), 30);
      expect(GoalRewards.forGoal(score: 70, target: 75), 15);
      expect(GoalRewards.forGoal(score: 69, target: 75), 0);
    });

    test('midterm entered 10, goal reached 30, steady study 5 and the whole plan 10', () {
      final lines = GoalRewards.forTerm(
        term([subject('a', midScore: 70, finalScore: 76, habit: 'h1')]),
        everyDay,
        after,
      );

      expect(
        {for (final line in lines) line.kind: line.pearls},
        {
          RewardKind.studyCheckpoint: 5,
          RewardKind.midterm: 10,
          RewardKind.goalReached: 30,
          RewardKind.planDone: 10,
        },
      );
    });

    test('the plan is rewarded whatever the score', () {
      expect(
        total([
          term([subject('a', finalScore: 20, habit: 'h1')]),
        ], sessions: everyDay),
        15,
      );
    });

    test('a lowered target is judged as the target in force, in full', () {
      final lowered = subject('a', finalScore: 70, target: 70).copyWith(loweredAt: mid);

      expect(
        total([
          term([lowered]),
        ]),
        30,
      );
    });

    test('nothing before it happens: no scores, no reward', () {
      expect(
        total([
          term([subject('a')]),
        ]),
        0,
      );
    });
  });

  group('never twice, never over the cap', () {
    final many = term([
      for (var i = 0; i < 6; i++) subject('s$i', midScore: 70, finalScore: 90, habit: 'h1'),
    ]);

    test('computing again gives the same total', () {
      expect(total([many], sessions: everyDay), total([many], sessions: everyDay));
    });

    test('one term pays at most 150', () {
      expect(total([many], sessions: everyDay), GoalRewards.termCap);
    });

    test('each fact appears once', () {
      final lines = GoalRewards.forTerm(many, everyDay, after);
      final keys = [for (final line in lines) '${line.recordId}/${line.kind}'];

      expect(keys.toSet().length, keys.length);
    });
  });

  group('milestones', () {
    Milestone milestone(String id, {DateTime? achieved, bool photo = false}) => Milestone(
      id: id,
      title: id,
      due: after,
      createdAt: start,
      achievedAt: achieved,
      provedByPhoto: photo,
    );

    test('10 self-confirmed, 20 with a photo, nothing until achieved', () {
      expect(total(const [], milestones: [milestone('a')]), 0);
      expect(total(const [], milestones: [milestone('a', achieved: mid)]), 10);
      expect(total(const [], milestones: [milestone('a', achieved: mid, photo: true)]), 20);
    });

    test('at most 40 a week, Monday to Sunday', () {
      final week = [
        for (var i = 0; i < 4; i++)
          milestone('m$i', achieved: DateTime(2026, 9, 14 + i), photo: true),
      ];

      expect(total(const [], milestones: week), GoalRewards.weekCap);
      expect(
        total(
          const [],
          milestones: [
            ...week,
            milestone('next', achieved: DateTime(2026, 9, 21), photo: true),
          ],
        ),
        60,
      );
    });

    // ADR-0018 amendment 1: the highest level counts, within the same weekly cap.
    test('30 when a friend confirmed, with or without a photo, never added up', () {
      for (final photo in [false, true]) {
        final item = milestone(
          'a',
          achieved: mid,
          photo: photo,
        ).confirmedByFriend(DateTime(2026, 10, 20));

        expect(total(const [], milestones: [item]), GoalRewards.milestoneByFriend);
        expect(total(const [], milestones: [item]), 30);
      }
    });

    test('confirmations stay within 40 a week and never lower the week total', () {
      final first = milestone('a', achieved: DateTime(2026, 9, 14), photo: true);
      final second = milestone('b', achieved: DateTime(2026, 9, 15), photo: true);
      final before = total(const [], milestones: [first, second]);
      final after = total(
        const [],
        milestones: [first, second.confirmedByFriend(DateTime(2026, 10, 1))],
      );

      expect(before, 40);
      expect(after, 40);
    });

    test('a confirmation is saved once, and only on an achieved milestone', () {
      final once = milestone('a', achieved: mid).confirmedByFriend(DateTime(2026, 10, 20));

      expect(
        once.confirmedByFriend(DateTime(2026, 11, 1)).friendConfirmedAt,
        DateTime(2026, 10, 20),
      );
      expect(milestone('b').confirmedByFriend(mid).friendConfirmedAt, isNull);
    });

    test('old records have no confirmation; a saved one survives a reload', () {
      final item = milestone('a', achieved: mid);
      final old = item.toMap()..remove('friendConfirmedAt');

      expect(Milestone.fromMap(old).friendConfirmedAt, isNull);
      expect(Milestone.fromMap(item.confirmedByFriend(last).toMap()).friendConfirmedAt, last);
    });

    test('achievable from the third day after creation', () {
      final item = milestone('a');

      expect(GoalRewards.canAchieve(item, DateTime(2026, 9, 9)), isFalse);
      expect(GoalRewards.canAchieve(item, DateTime(2026, 9, 10)), isTrue);
      expect(GoalRewards.canAchieve(milestone('b', achieved: mid), DateTime(2026, 12, 1)), isFalse);
    });
  });

  test('a subject that earned pearls or has a score cannot be removed', () {
    final plain = subject('a');
    final scored = subject('b', midScore: 60);
    final t = term([plain, scored]);

    expect(GoalRewards.canRemove(t, plain, const [], after), isTrue);
    expect(GoalRewards.canRemove(t, scored, const [], after), isFalse);
    // Steady study alone already earned the checkpoint.
    final steady = subject('c', habit: 'h1');
    expect(GoalRewards.canRemove(term([steady]), steady, everyDay, after), isFalse);
  });
}
