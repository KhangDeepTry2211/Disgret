// 4.3 Mục tiêu học kỳ (spec 033 FR-001): Diji's advice on a target, the final score needed, how much
// of a study plan is done, what may be entered when, and the remark at the end. Pure functions;
// constants here. Tests: test/term_rules_test.dart.
import 'dart:math' as math;

import '../data/date_utils.dart';
import '../data/models/session.dart';
import '../data/models/term.dart';

/// How a target compares with last term's score.
enum TargetAdvice {
  /// A rise of more than [TermRules.bigRise]: a lower target is suggested.
  tooHigh,

  /// Already strong and the rise is small.
  strong,

  /// A rise that steady study can reach.
  fine,

  /// Not higher than last term.
  keep,
}

enum TermProblem {
  noSubjects,
  tooShort,
  endsInPast,
  datesOutOfOrder,
  examsTooSoon,
  overlaps,
  openTermExists,
}

enum StudyTime { morning, afternoon, evening, night }

/// What the saved sessions say about when the student studied.
class StudyRemark {
  const StudyRemark({required this.time, required this.typicalMinutes});

  final StudyTime time;

  /// The median length of a session.
  final int typicalMinutes;
}

class TermRules {
  TermRules._();

  /// A rise above 1.0 point is "high"; the suggestion is 0.9 above last term.
  static const int bigRise = 10;
  static const int suggestedRise = 9;

  /// 8.0 and above counts as already strong.
  static const int strongScore = 80;

  /// "Đổi sang" lowers the target by 0.5.
  static const int lowerStep = 5;

  static const Duration minimumLength = Duration(days: 56);

  /// Exams are at least this far from the day a term is created; so is a project's "done".
  static const int leadDays = 3;

  /// The remark needs this many sessions.
  static const int remarkSessions = 3;

  static TargetAdvice advise({required int previous, required int target}) {
    final rise = target - previous;
    if (rise > bigRise) return TargetAdvice.tooHigh;
    if (previous >= strongScore) return TargetAdvice.strong;
    return rise > 0 ? TargetAdvice.fine : TargetAdvice.keep;
  }

  static int suggestedTarget(int previous) => math.min(previous + suggestedRise, Subject.maxScore);

  /// The exam score still needed for [target], rounded up to a tenth; may exceed the scale.
  /// `final = weight × midterm + (1 − weight) × exam`.
  static int neededFinal({required int mid, required int target, required int midWeight}) {
    final numerator = target * 100 - mid * midWeight;
    final rest = 100 - midWeight;
    return numerator <= 0 ? 0 : (numerator + rest - 1) ~/ rest;
  }

  /// The best final result still possible after [mid].
  static int reachable({required int mid, required int midWeight}) =>
      (mid * midWeight + Subject.maxScore * (100 - midWeight)) ~/ 100;

  /// The lower target offered at midterm; null when nothing lower makes sense.
  static int? lowerTarget({required int mid, required int target, required int midWeight}) {
    final offer = math.max(
      0,
      math.min(target - lowerStep, reachable(mid: mid, midWeight: midWeight)),
    );
    return offer < target ? offer : null;
  }

  /// Why [draft] cannot be started on [today]; empty when it can.
  static Set<TermProblem> problems(Term draft, DateTime today, Iterable<Term> others) {
    final day = dateOnly(today);
    final earliestExam = DateTime(day.year, day.month, day.day + leadDays);
    return {
      if (draft.subjects.isEmpty) TermProblem.noSubjects,
      if (draft.end.difference(draft.start) < minimumLength) TermProblem.tooShort,
      if (draft.end.isBefore(day)) TermProblem.endsInPast,
      if (draft.midtermDate.isBefore(draft.start) ||
          draft.finalDate.isBefore(draft.midtermDate) ||
          draft.end.isBefore(draft.finalDate))
        TermProblem.datesOutOfOrder,
      if (draft.midtermDate.isBefore(earliestExam) || draft.finalDate.isBefore(earliestExam))
        TermProblem.examsTooSoon,
      if (others.any((term) => !draft.start.isAfter(term.end))) TermProblem.overlaps,
      if (others.any((term) => !term.isFinished && !term.end.isBefore(day)))
        TermProblem.openTermExists,
    };
  }

  static bool canEnterMidterm(Term term, Subject subject, DateTime today) =>
      subject.midScore == null &&
      subject.finalScore == null &&
      !dateOnly(today).isBefore(term.midtermDate);

  static bool canEnterFinal(Term term, Subject subject, DateTime today) =>
      subject.finalScore == null && !dateOnly(today).isBefore(term.finalDate);

  static bool canMarkProject(Term term, Subject subject, DateTime today) {
    final earliest = DateTime(
      term.createdAt.year,
      term.createdAt.month,
      term.createdAt.day + leadDays,
    );
    return subject.projectDate != null &&
        subject.projectDoneAt == null &&
        subject.finalScore == null &&
        !dateOnly(today).isBefore(earliest);
  }

  /// The share (0 to 1) of planned study days done between [from] and [to], both included: in each
  /// week of the window at most [Subject.daysPerWeek] days count (part weeks are scaled), and a day
  /// counts when its sessions of the subject's habit reach the planned minutes. Null when nothing
  /// can be measured.
  static double? planShare(
    Iterable<Session> sessions,
    Subject subject, {
    required DateTime from,
    required DateTime to,
  }) {
    final habit = subject.habitId;
    if (habit == null || to.isBefore(from)) return null;
    final seconds = <DateTime, int>{};
    for (final session in sessions) {
      if (session.habitId != habit) continue;
      final day = dateOnly(session.start);
      seconds[day] = (seconds[day] ?? 0) + session.focusedSeconds;
    }
    var planned = 0;
    var done = 0;
    var weekStart = dateOnly(from);
    while (!weekStart.isAfter(to)) {
      var length = 0;
      var studied = 0;
      for (var i = 0; i < 7; i++) {
        final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
        if (day.isAfter(to)) break;
        length++;
        if ((seconds[day] ?? 0) >= subject.minutesPerDay * 60) studied++;
      }
      final wanted = (subject.daysPerWeek * length / 7).round();
      planned += wanted;
      done += math.min(studied, wanted);
      weekStart = DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
    }
    return planned == 0 ? null : done / planned;
  }

  static StudyTime timeOf(DateTime start) => switch (start.hour) {
    >= 5 && < 11 => StudyTime.morning,
    >= 11 && < 17 => StudyTime.afternoon,
    >= 17 && < 22 => StudyTime.evening,
    _ => StudyTime.night,
  };

  /// What the sessions of [habitId] between [from] and [to] show; null with too few of them.
  static StudyRemark? remark(
    Iterable<Session> sessions, {
    required String? habitId,
    required DateTime from,
    required DateTime to,
  }) {
    final mine = [
      for (final session in sessions)
        if ((habitId == null || session.habitId == habitId) &&
            session.focusedSeconds > 0 &&
            !dateOnly(session.start).isBefore(from) &&
            !dateOnly(session.start).isAfter(to))
          session,
    ];
    if (mine.length < remarkSessions) return null;
    final totals = <StudyTime, int>{};
    for (final session in mine) {
      final time = timeOf(session.start);
      totals[time] = (totals[time] ?? 0) + session.focusedSeconds;
    }
    final best = totals.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final lengths = [for (final session in mine) session.focusedSeconds ~/ 60]..sort();
    return StudyRemark(time: best, typicalMinutes: lengths[lengths.length ~/ 2]);
  }
}
