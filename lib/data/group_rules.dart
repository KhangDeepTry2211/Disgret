// 6.4 Luật nhóm học (spec 038 phase 6, ADR-0025): limits, the credit-weighted average, whether
// entered grades meet an achievement and the link that invites. Pure: no Hive, no Firebase.
// Tests: test/group_rules_test.dart.
import 'dart:math';

import 'models/groups.dart';

class GroupRules {
  GroupRules._();

  static const int maxAdmins = 5;
  static const int minAdminsToClaim = 2;
  static const int maxMembers = 150;
  static const int maxAchievements = 12;
  static const int nameMax = 40;
  static const int titleMax = 60;
  static const int subjectMax = 40;
  static const int maxEntries = 20;
  static const int maxCredits = 12;
  static const double maxGrade = 10;

  /// A subject is passed from this grade up.
  static const double passGrade = 5;

  /// A claim nobody reviews is closed, and its photo deleted, after this long.
  static const Duration proofLife = Duration(days: 14);

  static bool isValidEntry(GradeEntry e) =>
      e.subject.trim().isNotEmpty &&
      e.subject.trim().length <= subjectMax &&
      e.credits >= 1 &&
      e.credits <= maxCredits &&
      e.grade >= 0 &&
      e.grade <= maxGrade;

  /// Σ(grade × credits) / Σcredits, to two decimals; null without credits.
  static double? weightedAverage(Iterable<GradeEntry> entries) {
    var sum = 0.0;
    var credits = 0;
    for (final entry in entries) {
      sum += entry.grade * entry.credits;
      credits += entry.credits;
    }
    if (credits <= 0) return null;
    return (sum / credits * 100).round() / 100;
  }

  /// How many entered subjects reach the grade a counting achievement asks for.
  static int counted(Achievement achievement, Iterable<GradeEntry> entries) =>
      entries.where((e) => e.grade >= achievement.grade).length;

  static bool meets(Achievement achievement, List<GradeEntry> entries) {
    if (entries.isEmpty) return false;
    return switch (achievement.type) {
      AchievementType.countGte => counted(achievement, entries) >= achievement.threshold,
      AchievementType.avgGte => weightedAverage(entries)! >= achievement.threshold,
      AchievementType.allPass => entries.every((e) => e.grade >= passGrade),
    };
  }

  /// Whether an achievement can be saved.
  static bool isValidAchievement({
    required String title,
    required AchievementType type,
    required double threshold,
    required double grade,
  }) {
    final name = title.trim();
    if (name.isEmpty || name.length > titleMax) return false;
    return switch (type) {
      AchievementType.countGte =>
        threshold >= 1 &&
            threshold <= maxEntries &&
            threshold == threshold.roundToDouble() &&
            grade > 0 &&
            grade <= maxGrade,
      AchievementType.avgGte => threshold > 0 && threshold <= maxGrade,
      AchievementType.allPass => true,
    };
  }

  static bool isValidName(String name) {
    final length = name.trim().length;
    return length >= 1 && length <= nameMax;
  }

  /// The open claims an admin's cleanup closes: nobody reviewed them in time.
  static List<Claim> overdue(Iterable<Claim> pending, DateTime now) => [
    for (final claim in pending)
      if (claim.status == ClaimStatus.pending && now.difference(claim.createdAt) >= proofLife)
        claim,
  ];

  static const String _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';

  static String newCode(Random random) =>
      List.generate(16, (_) => _codeAlphabet[random.nextInt(_codeAlphabet.length)]).join();

  /// The part of an invitation link after `/join/`.
  static String linkToken(String groupId, String code) => '$groupId.$code';

  static ({String groupId, String code})? parseToken(String token) {
    final match = RegExp(r'([A-Za-z0-9_-]+)\.([A-Za-z0-9]{8,40})$').firstMatch(token.trim());
    return match == null ? null : (groupId: match.group(1)!, code: match.group(2)!);
  }
}
