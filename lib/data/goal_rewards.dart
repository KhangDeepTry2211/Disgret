// 5.4 Ngọc trai từ mục tiêu học kỳ và cột mốc (spec 033, ADR-0018): a second pure source next to
// pearls.dart. Computed from the saved records every time; nothing is stored, so nothing can be
// counted twice. Tests: test/goal_rewards_test.dart.
import 'dart:math' as math;

import '../services/term_rules.dart';
import 'date_utils.dart';
import 'models/milestone.dart';
import 'models/session.dart';
import 'models/term.dart';

enum RewardKind { studyCheckpoint, midterm, project, goalReached, goalNear, planDone, milestone }

/// One rewarded fact: which record, why, when, and the pearls it earned after the caps.
class RewardLine {
  const RewardLine({
    required this.recordId,
    required this.kind,
    required this.date,
    required this.pearls,
  });

  /// The subject's or the milestone's id.
  final String recordId;
  final RewardKind kind;
  final DateTime date;
  final int pearls;
}

class GoalRewards {
  GoalRewards._();

  static const int reached = 30;
  static const int near = 15;

  /// "Gần đạt": at most 0.5 below the target.
  static const int nearGap = 5;
  static const int planDone = 10;
  static const int studyCheckpoint = 5;
  static const int midterm = 10;
  static const int project = 10;
  static const int milestone = 10;
  static const int milestoneWithPhoto = 20;

  /// Confirmed by a friend (amendment 1): the highest level counts, they do not add up.
  static const int milestoneByFriend = 30;

  /// What an achieved milestone is worth before the weekly cap.
  static int valueOf(Milestone item) => item.friendConfirmedAt != null
      ? milestoneByFriend
      : item.provedByPhoto
      ? milestoneWithPhoto
      : milestone;

  /// Share of the planned study days that counts as done.
  static const double planShare = 0.8;

  static const int termCap = 150;
  static const int weekCap = 40;

  /// A milestone can be achieved this many days after it was created.
  static const int milestoneWaitDays = 3;

  static DateTime earliestAchieve(Milestone milestone) => DateTime(
    milestone.createdAt.year,
    milestone.createdAt.month,
    milestone.createdAt.day + milestoneWaitDays,
  );

  static bool canAchieve(Milestone milestone, DateTime today) =>
      !milestone.isAchieved && !dateOnly(today).isBefore(earliestAchieve(milestone));

  /// Pearls the final score alone earns.
  static int forGoal({required int score, required int target}) => score >= target
      ? reached
      : target - score <= nearGap
      ? near
      : 0;

  /// Cuts [facts] (already in order) to [cap] in total.
  static List<RewardLine> _capped(List<RewardLine> facts, int cap) {
    var left = cap;
    return [
      for (final fact in facts)
        () {
          final pearls = math.min(fact.pearls, left);
          left -= pearls;
          return RewardLine(
            recordId: fact.recordId,
            kind: fact.kind,
            date: fact.date,
            pearls: pearls,
          );
        }(),
    ];
  }

  /// Oldest first, then by record and rule, so the cap always cuts the same facts.
  static int _order(RewardLine a, RewardLine b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byRecord = a.recordId.compareTo(b.recordId);
    return byRecord != 0 ? byRecord : a.kind.index.compareTo(b.kind.index);
  }

  /// Every rewarded fact of [term] as of [today], within the term cap.
  static List<RewardLine> forTerm(Term term, Iterable<Session> sessions, DateTime today) {
    final day = dateOnly(today);
    final facts = <RewardLine>[];
    for (final subject in term.subjects) {
      void add(RewardKind kind, DateTime date, int pearls) {
        if (pearls > 0) {
          facts.add(RewardLine(recordId: subject.id, kind: kind, date: date, pearls: pearls));
        }
      }

      // "Học đều": measured once the midterm date has passed.
      final steady = TermRules.planShare(sessions, subject, from: term.start, to: term.midtermDate);
      if (day.isAfter(term.midtermDate) && (steady ?? 0) >= planShare) {
        add(RewardKind.studyCheckpoint, term.midtermDate, studyCheckpoint);
      }
      if (subject.midScore != null) {
        add(RewardKind.midterm, subject.midAt ?? term.midtermDate, midterm);
      }
      final projectAt = subject.projectDoneAt;
      if (projectAt != null) add(RewardKind.project, projectAt, project);

      final score = subject.finalScore;
      if (score == null) continue;
      final at = subject.finalAt ?? term.finalDate;
      final goal = forGoal(score: score, target: subject.target);
      add(goal == reached ? RewardKind.goalReached : RewardKind.goalNear, at, goal);
      final whole = TermRules.planShare(sessions, subject, from: term.start, to: term.finalDate);
      if ((whole ?? 0) >= planShare) add(RewardKind.planDone, at, planDone);
    }
    return _capped(facts..sort(_order), termCap);
  }

  /// Achieved milestones, within the weekly cap (weeks run Monday to Sunday).
  static List<RewardLine> forMilestones(Iterable<Milestone> milestones) {
    final weeks = <DateTime, List<RewardLine>>{};
    for (final item in milestones) {
      final at = item.achievedAt;
      if (at == null) continue;
      final monday = DateTime(at.year, at.month, at.day - (at.weekday - DateTime.monday));
      weeks
          .putIfAbsent(monday, () => [])
          .add(
            RewardLine(
              recordId: item.id,
              kind: RewardKind.milestone,
              date: at,
              pearls: valueOf(item),
            ),
          );
    }
    return [for (final week in weeks.values) ..._capped(week..sort(_order), weekCap)];
  }

  static int total({
    required Iterable<Term> terms,
    required Iterable<Milestone> milestones,
    required Iterable<Session> sessions,
    required DateTime today,
  }) {
    int sum(Iterable<RewardLine> lines) => lines.fold(0, (total, line) => total + line.pearls);
    return terms.fold(0, (total, term) => total + sum(forTerm(term, sessions, today))) +
        sum(forMilestones(milestones));
  }

  /// A subject that earned nothing and has no score entered may still be removed.
  static bool canRemove(Term term, Subject subject, Iterable<Session> sessions, DateTime today) =>
      subject.midScore == null &&
      subject.finalScore == null &&
      subject.projectDoneAt == null &&
      forTerm(term, sessions, today).every((line) => line.recordId != subject.id);
}
