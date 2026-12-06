// 4.3 Term goal rules (spec 033 FR-001): advice, the score needed, the plan share, the checks and
// the remark.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/services/term_rules.dart';

Session session(DateTime start, {int minutes = 30, String habit = 'h1', String? id}) => Session(
  id: id ?? '${start.toIso8601String()}-$habit',
  habitId: habit,
  start: start,
  plannedMinutes: minutes,
  focusedSeconds: minutes * 60,
  distractionCount: 0,
);

void main() {
  final today = DateTime(2026, 9, 1);
  const subject = Subject(id: 's1', name: 'Toán', previous: 59, target: 75, habitId: 'h1');
  Term term({
    DateTime? start,
    DateTime? end,
    DateTime? mid,
    DateTime? last,
    List<Subject> subjects = const [subject],
  }) => Term(
    id: 't1',
    level: StudyLevel.university,
    createdAt: today,
    start: start ?? today,
    end: end ?? DateTime(2027, 1, 10),
    midtermDate: mid ?? DateTime(2026, 10, 20),
    finalDate: last ?? DateTime(2027, 1, 5),
    subjects: subjects,
  );

  group('advice on a target', () {
    test('a rise above 1.0 is high; the suggestion is 0.9 above last term', () {
      expect(TermRules.advise(previous: 59, target: 75), TargetAdvice.tooHigh);
      expect(TermRules.suggestedTarget(59), 68);
      expect(TermRules.advise(previous: 59, target: 69), TargetAdvice.fine);
      expect(TermRules.advise(previous: 59, target: 70), TargetAdvice.tooHigh);
    });

    test('strong, steady and unchanged targets', () {
      expect(TermRules.advise(previous: 82, target: 85), TargetAdvice.strong);
      expect(TermRules.advise(previous: 68, target: 75), TargetAdvice.fine);
      expect(TermRules.advise(previous: 68, target: 68), TargetAdvice.keep);
    });

    test('the suggestion never passes 10', () => expect(TermRules.suggestedTarget(96), 100));
  });

  group('the final score needed', () {
    test('midterm 6.5, target 7.5, weight 40%: 8.2 (rounded up)', () {
      expect(TermRules.neededFinal(mid: 65, target: 75, midWeight: 40), 82);
    });

    test('a third as the weight gives the board\'s 8.0', () {
      expect(TermRules.neededFinal(mid: 65, target: 75, midWeight: 33), 80);
    });

    test('already secured is zero; out of reach exceeds 10', () {
      expect(TermRules.neededFinal(mid: 100, target: 40, midWeight: 50), 0);
      expect(TermRules.neededFinal(mid: 20, target: 90, midWeight: 50), greaterThan(100));
      expect(TermRules.reachable(mid: 20, midWeight: 50), 60);
    });

    test('the lower target is 0.5 down, or the best still reachable', () {
      expect(TermRules.lowerTarget(mid: 65, target: 75, midWeight: 40), 70);
      expect(TermRules.lowerTarget(mid: 20, target: 90, midWeight: 50), 60);
      expect(TermRules.lowerTarget(mid: 0, target: 0, midWeight: 40), isNull);
    });
  });

  group('starting a term', () {
    test('a normal one has no problem', () {
      expect(TermRules.problems(term(), today, const []), isEmpty);
    });

    test('too short, past, out of order, exams too soon, empty', () {
      expect(
        TermRules.problems(
          term(end: DateTime(2026, 10, 1), mid: DateTime(2026, 9, 10), last: DateTime(2026, 9, 30)),
          today,
          const [],
        ),
        {TermProblem.tooShort},
      );
      expect(
        TermRules.problems(
          term(
            start: DateTime(2026, 1, 1),
            end: DateTime(2026, 5, 1),
            mid: DateTime(2026, 3, 1),
            last: DateTime(2026, 4, 20),
          ),
          today,
          const [],
        ),
        containsAll([TermProblem.endsInPast, TermProblem.examsTooSoon]),
      );
      expect(TermRules.problems(term(mid: DateTime(2027, 1, 8)), today, const []), {
        TermProblem.datesOutOfOrder,
      });
      expect(TermRules.problems(term(mid: DateTime(2026, 9, 3)), today, const []), {
        TermProblem.examsTooSoon,
      });
      expect(TermRules.problems(term(subjects: const []), today, const []), {
        TermProblem.noSubjects,
      });
    });

    test('a second term may not overlap and not while one is open', () {
      final next = term(
        start: DateTime(2027, 2, 1),
        end: DateTime(2027, 6, 1),
        mid: DateTime(2027, 3, 20),
        last: DateTime(2027, 5, 20),
      );

      expect(TermRules.problems(next, today, [term()]), {TermProblem.openTermExists});
      final finished = term(subjects: [subject.copyWith(finalScore: 80, finalAt: today)]);
      expect(TermRules.problems(next, today, [finished]), isEmpty);
      expect(TermRules.problems(term(), today, [finished]), contains(TermProblem.overlaps));
    });
  });

  group('what may be entered', () {
    test('midterm and final from their dates, once', () {
      final t = term();
      expect(TermRules.canEnterMidterm(t, subject, DateTime(2026, 10, 19)), isFalse);
      expect(TermRules.canEnterMidterm(t, subject, DateTime(2026, 10, 20)), isTrue);
      expect(
        TermRules.canEnterMidterm(t, subject.copyWith(midScore: 60), DateTime(2026, 10, 21)),
        isFalse,
      );
      expect(TermRules.canEnterFinal(t, subject, DateTime(2027, 1, 4)), isFalse);
      expect(TermRules.canEnterFinal(t, subject, DateTime(2027, 1, 5)), isTrue);
    });

    test('a project may be marked from three days after the term was made', () {
      final withProject = Subject(
        id: 's2',
        name: 'Lập trình',
        previous: 70,
        target: 75,
        projectDate: DateTime(2026, 11, 1),
      );
      final t = term(subjects: [withProject]);
      expect(TermRules.canMarkProject(t, withProject, DateTime(2026, 9, 3)), isFalse);
      expect(TermRules.canMarkProject(t, withProject, DateTime(2026, 9, 4)), isTrue);
    });
  });

  group('the study plan', () {
    final from = DateTime(2026, 9, 7); // a Monday
    final to = DateTime(2026, 9, 20); // two weeks

    test('5 days a week: only 5 of a week count', () {
      final sessions = [for (var i = 0; i < 7; i++) session(DateTime(2026, 9, 7 + i, 19))];

      expect(TermRules.planShare(sessions, subject, from: from, to: to), 0.5);
    });

    test('a day needs the planned minutes, summed over its sessions', () {
      final sessions = [
        session(DateTime(2026, 9, 7, 8), minutes: 20, id: 'a'),
        session(DateTime(2026, 9, 7, 20), minutes: 10, id: 'b'),
        session(DateTime(2026, 9, 8, 20), minutes: 29),
        session(DateTime(2026, 9, 9, 20), habit: 'other'),
      ];

      expect(TermRules.planShare(sessions, subject, from: from, to: to), 0.1);
    });

    test('nothing to measure without a habit', () {
      const unlinked = Subject(id: 's', name: 'A', previous: 50, target: 60);

      expect(TermRules.planShare(const [], unlinked, from: from, to: to), isNull);
    });
  });

  group('the remark', () {
    final from = DateTime(2026, 9, 1);
    final to = DateTime(2026, 12, 31);

    test('the most used time of day and the usual length', () {
      final remark = TermRules.remark(
        [
          session(DateTime(2026, 9, 7, 19), minutes: 25),
          session(DateTime(2026, 9, 8, 20), minutes: 45),
          session(DateTime(2026, 9, 9, 7), minutes: 30),
        ],
        habitId: 'h1',
        from: from,
        to: to,
      )!;

      expect(remark.time, StudyTime.evening);
      expect(remark.typicalMinutes, 30);
    });

    test('too few sessions: no remark', () {
      expect(
        TermRules.remark(
          [session(DateTime(2026, 9, 7, 19)), session(DateTime(2026, 9, 8, 19))],
          habitId: 'h1',
          from: from,
          to: to,
        ),
        isNull,
      );
    });
  });
}
