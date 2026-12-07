// 6.4 Nhóm học (spec 038 phase 6, ADR-0025): the shared records of study groups. A group has no
// chat and no posts. Unknown enum values read as a default. Conversion to Firestore types lives in
// the store.

enum GroupColor { blue, green, pink, amber, violet }

enum JoinMode { invite, link }

class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.name,
    required this.color,
    required this.joinMode,
    required this.adminUids,
    required this.memberCount,
    this.ownerUid = '',
  });

  final String id;
  final String name;
  final GroupColor color;
  final JoinMode joinMode;
  final String ownerUid;
  final List<String> adminUids;
  final int memberCount;

  bool isAdmin(String uid) => adminUids.contains(uid);

  StudyGroup copyWith({
    String? name,
    GroupColor? color,
    JoinMode? joinMode,
    List<String>? adminUids,
    int? memberCount,
  }) => StudyGroup(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    joinMode: joinMode ?? this.joinMode,
    ownerUid: ownerUid,
    adminUids: adminUids ?? this.adminUids,
    memberCount: memberCount ?? this.memberCount,
  );
}

/// A student's own record of a group they are in. Their friends read it for the profile, so what is
/// stored there is the group's name and colour and nothing else, not even when they joined.
class GroupMembership {
  const GroupMembership({
    required this.groupId,
    this.joinedAt,
    this.name = '',
    this.color = GroupColor.blue,
  });

  final String groupId;

  /// Only on the student's own page, read from the group's member list.
  final DateTime? joinedAt;

  /// Empty until the student's app has copied it from the group.
  final String name;
  final GroupColor color;
}

class GroupMember {
  const GroupMember({required this.uid, required this.name, required this.joinedAt});

  final String uid;

  /// The share name: members need not be friends.
  final String name;
  final DateTime joinedAt;
}

/// How an achievement is earned.
enum AchievementType {
  /// At least [Achievement.threshold] subjects with a grade of [Achievement.grade] or more.
  countGte('count_gte'),

  /// A credit-weighted average of [Achievement.threshold] or more.
  avgGte('avg_gte'),

  /// Every entered subject passed.
  allPass('all_pass');

  const AchievementType(this.wire);

  final String wire;

  static AchievementType parse(Object? value) =>
      values.firstWhere((type) => type.wire == value, orElse: () => allPass);
}

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.type,
    required this.itemId,
    required this.createdAt,
    this.threshold = 0,
    this.grade = 0,
  });

  final String id;
  final String title;
  final AchievementType type;

  /// Subjects needed ([AchievementType.countGte]) or the average ([AchievementType.avgGte]).
  final double threshold;

  /// The grade a subject must reach to be counted ([AchievementType.countGte]).
  final double grade;

  /// The accessory it gives: a name of `DizzyAccessory`.
  final String itemId;
  final DateTime createdAt;
}

class GradeEntry {
  const GradeEntry({required this.subject, required this.credits, required this.grade});

  final String subject;
  final int credits;
  final double grade;

  Map<String, dynamic> toMap() => {'subject': subject, 'credits': credits, 'grade': grade};

  factory GradeEntry.fromMap(Map<dynamic, dynamic> map) => GradeEntry(
    subject: map['subject'] as String? ?? '',
    credits: (map['credits'] as num? ?? 0).toInt(),
    grade: (map['grade'] as num? ?? 0).toDouble(),
  );
}

enum ClaimStatus {
  pending,
  approved,
  rejected,
  withdrawn;

  static ClaimStatus parse(Object? value) => values.asNameMap()[value] ?? withdrawn;
}

enum RejectReason {
  unclear('unclear'),
  mismatch('mismatch'),
  missingSubject('missing_subject'),

  /// The photo still showed something that should have been covered.
  uncovered('uncovered'),

  /// Nobody reviewed it in time; the photo was removed.
  expired('expired');

  const RejectReason(this.wire);

  final String wire;

  static RejectReason? parse(Object? value) {
    for (final reason in values) {
      if (reason.wire == value) return reason;
    }
    return null;
  }
}

class Claim {
  const Claim({
    required this.claimantUid,
    required this.claimantName,
    required this.achievementId,
    required this.entries,
    required this.computedAvg,
    required this.createdAt,
    this.status = ClaimStatus.pending,
    this.rejectReason,
    this.decidedAt,
  });

  final String claimantUid;
  final String claimantName;
  final String achievementId;
  final List<GradeEntry> entries;
  final double computedAvg;
  final ClaimStatus status;
  final RejectReason? rejectReason;
  final DateTime createdAt;
  final DateTime? decidedAt;

  /// One claim per student and achievement.
  String get id => '${claimantUid}_$achievementId';

  Claim decided(ClaimStatus status, DateTime at, [RejectReason? reason]) => Claim(
    claimantUid: claimantUid,
    claimantName: claimantName,
    achievementId: achievementId,
    entries: entries,
    computedAvg: computedAvg,
    createdAt: createdAt,
    status: status,
    rejectReason: reason,
    decidedAt: at,
  );
}

/// A line of "Mới nhận danh hiệu", seen by the group's members.
class GroupAward {
  const GroupAward({
    required this.uid,
    required this.name,
    required this.achievementId,
    required this.title,
    required this.itemId,
    required this.awardedAt,
  });

  final String uid;
  final String name;
  final String achievementId;
  final String title;
  final String itemId;
  final DateTime awardedAt;

  String get id => '${uid}_$achievementId';
}

/// A title a student earned. Friends read it, so it holds only what the profile shows and no date.
class EarnedTitle {
  const EarnedTitle({
    required this.groupId,
    required this.groupName,
    required this.achievementId,
    required this.title,
    required this.itemId,
    this.worn = false,
  });

  final String groupId;
  final String groupName;
  final String achievementId;
  final String title;
  final String itemId;
  final bool worn;

  String get id => '${groupId}_$achievementId';

  EarnedTitle wearing(bool value) => EarnedTitle(
    groupId: groupId,
    groupName: groupName,
    achievementId: achievementId,
    title: title,
    itemId: itemId,
    worn: value,
  );
}

/// The card friends of the winner see for 24 hours.
class AwardCard {
  const AwardCard({
    required this.owner,
    required this.ownerName,
    required this.groupId,
    required this.groupName,
    required this.achievementId,
    required this.title,
    required this.itemId,
    required this.createdAt,
    required this.expiresAt,
  });

  final String owner;
  final String ownerName;
  final String groupId;
  final String groupName;
  final String achievementId;
  final String title;
  final String itemId;
  final DateTime createdAt;
  final DateTime expiresAt;

  String get id => '${groupId}_${owner}_$achievementId';
}

class GroupInvite {
  const GroupInvite({
    required this.groupId,
    required this.uid,
    required this.groupName,
    required this.createdAt,
  });

  final String groupId;
  final String uid;
  final String groupName;
  final DateTime createdAt;
}
