// 6.4 Nhóm học (spec 038 phase 6, ADR-0025): the actions screens use, on top of [GroupsStore].
// Rules live in lib/data/group_rules.dart; the server rules are the guard. Tests:
// test/groups_service_test.dart.
import 'dart:math';
import 'dart:typed_data';

import '../data/group_rules.dart';
import '../data/models/groups.dart';
import 'friends_store.dart' show FriendsDenied;
import 'groups_store.dart';

enum JoinGroupResult { ok, already, refused }

enum LeaveResult { left, closed, needsAnotherAdmin }

/// Everything a group's page shows.
class GroupPage {
  const GroupPage({
    required this.group,
    required this.achievements,
    required this.awards,
    required this.mine,
    required this.me,
    this.pending = const [],
    this.members = const [],
    this.code,
  });

  final StudyGroup group;
  final List<Achievement> achievements;
  final List<GroupAward> awards;

  /// This student's claims, by achievement id.
  final Map<String, Claim> mine;
  final String me;

  /// Admins only: claims waiting for someone else's decision (their own are not listed).
  final List<Claim> pending;
  final List<GroupMember> members;

  /// Admins only: the code of the invitation link.
  final String? code;

  bool get isAdmin => group.isAdmin(me);

  bool get canClaim => group.adminUids.length >= GroupRules.minAdminsToClaim;
}

class GroupsService {
  GroupsService({required this.store, DateTime Function()? clock, Random? random})
    : _clock = clock ?? DateTime.now,
      _random = random ?? Random.secure();

  final GroupsStore store;
  final DateTime Function() _clock;
  final Random _random;

  static const int awardsShown = 8;

  /// A little under 24 hours of slack for a clock that is off, as for photos.
  static const Duration cardLife = Duration(hours: 24);

  String _newId() =>
      '${_clock().millisecondsSinceEpoch.toRadixString(36)}'
      '${List.generate(10, (_) => _random.nextInt(36).toRadixString(36)).join()}';

  /// The new group's id.
  Future<String> create({
    required String me,
    required String myName,
    required String name,
    required GroupColor color,
    required JoinMode joinMode,
    List<Achievement> achievements = const [],
  }) async {
    final group = StudyGroup(
      id: _newId(),
      name: name.trim(),
      color: color,
      joinMode: joinMode,
      ownerUid: me,
      adminUids: [me],
      memberCount: 1,
    );
    await store.createGroup(group, founderName: myName, code: GroupRules.newCode(_random));
    for (final achievement in achievements) {
      await store.saveAchievement(group.id, achievement);
    }
    return group.id;
  }

  Achievement newAchievement({
    required String title,
    required AchievementType type,
    required double threshold,
    required double grade,
    required String itemId,
    int order = 0,
  }) => Achievement(
    id: _newId(),
    title: title.trim(),
    type: type,
    threshold: type == AchievementType.allPass ? 0 : threshold,
    grade: type == AchievementType.countGte ? grade : 0,
    itemId: itemId,
    createdAt: _clock().add(Duration(milliseconds: order)),
  );

  Future<List<StudyGroup>> myGroups(String me) async {
    final groups = <StudyGroup>[];
    for (final membership in await store.memberships(me)) {
      final group = await store.group(membership.groupId);
      if (group == null) continue;
      groups.add(group);
      if (membership.name != group.name || membership.color != group.color) {
        await _copyLook(me, group);
      }
    }
    return groups..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// What friends read on the profile. Not worth failing over: the next visit tries again.
  Future<void> _copyLook(String me, StudyGroup group) async {
    try {
      await store.setMembershipLook(me, group);
    } on Exception {
      // Kept for the next time the groups are loaded.
    }
  }

  Future<void> _afterJoining(String gid, String me) async {
    try {
      final group = await store.group(gid);
      if (group != null) await _copyLook(me, group);
    } on Exception {
      // The same: myGroups copies it later.
    }
  }

  /// What a friend may see of [uid]: the groups and titles, never a grade or a photo.
  /// [own] adds the join dates, which only the student's own page shows.
  Future<({List<GroupMembership> groups, List<EarnedTitle> titles})> profileOf(
    String uid, {
    bool own = false,
  }) async {
    var groups = await store.memberships(uid);
    if (own) {
      groups = [
        for (final m in groups)
          GroupMembership(
            groupId: m.groupId,
            joinedAt: await store.joinedAt(m.groupId, uid),
            name: m.name,
            color: m.color,
          ),
      ];
    }
    return (groups: groups, titles: await store.titles(uid));
  }

  /// Null when the group is gone or this student is not in it.
  Future<GroupPage?> page(String gid, String me) async {
    final group = await store.group(gid);
    if (group == null) return null;
    final admin = group.isAdmin(me);
    final achievements = await store.achievements(gid);
    final awards = await store.awards(gid, limit: awardsShown);
    final mine = {for (final claim in await store.myClaims(gid, me)) claim.achievementId: claim};
    var pending = const <Claim>[];
    if (admin) {
      pending = await _openQueue(gid, me, {for (final a in achievements) a.id});
    }
    return GroupPage(
      group: group,
      achievements: achievements,
      awards: awards,
      mine: mine,
      me: me,
      pending: pending,
      members: admin ? await store.members(gid) : const [],
      code: admin ? await store.joinCode(gid) : null,
    );
  }

  /// Opening the queue also cleans it (FR-058): claims nobody reviewed in time, or for an
  /// achievement since deleted, are closed and their photos deleted. An admin's own claim is not
  /// theirs to see or decide.
  Future<List<Claim>> _openQueue(String gid, String me, Set<String> achievements) async {
    final waiting = await store.pendingClaims(gid);
    final late = [
      ...GroupRules.overdue(waiting, _clock()),
      for (final claim in waiting)
        if (!achievements.contains(claim.achievementId)) claim,
    ].where((c) => c.claimantUid != me).toSet();
    for (final claim in late) {
      await store.reject(gid, claim, RejectReason.expired, reviewer: me);
    }
    final closed = {for (final claim in late) claim.id};
    return [
      for (final claim in waiting)
        if (claim.claimantUid != me && !closed.contains(claim.id)) claim,
    ];
  }

  Future<JoinGroupResult> joinByLink(String token, String me, String myName) async {
    final parsed = GroupRules.parseToken(token);
    if (parsed == null) return JoinGroupResult.refused;
    if ((await store.myGroupIds(me)).contains(parsed.groupId)) return JoinGroupResult.already;
    try {
      await store.join(parsed.groupId, me, myName, code: parsed.code);
    } on FriendsDenied {
      return JoinGroupResult.refused;
    }
    await _afterJoining(parsed.groupId, me);
    return JoinGroupResult.ok;
  }

  Future<JoinGroupResult> acceptInvite(GroupInvite invite, String myName) async {
    try {
      await store.join(invite.groupId, invite.uid, myName);
    } on FriendsDenied {
      return JoinGroupResult.refused;
    }
    await store.deleteInvite(invite.groupId, invite.uid);
    await _afterJoining(invite.groupId, invite.uid);
    return JoinGroupResult.ok;
  }

  /// A group is left with another admin in it, or closed by its last member.
  Future<LeaveResult> leave(String gid, String me) async {
    final group = await store.group(gid);
    if (group == null) return LeaveResult.left;
    if (group.memberCount <= 1) {
      await store.closeGroup(gid, me);
      return LeaveResult.closed;
    }
    if (group.isAdmin(me) && group.adminUids.length == 1) return LeaveResult.needsAnotherAdmin;
    // The grades typed for claims that earned nothing do not stay behind. An approved claim does:
    // it is the group's record of the title.
    for (final claim in await store.myClaims(gid, me)) {
      if (claim.status != ClaimStatus.approved) await store.deleteClaim(gid, claim.id);
    }
    await store.leave(gid, me);
    return LeaveResult.left;
  }

  /// Sends a claim. False when the group has too few admins or the entries do not meet the rule.
  Future<bool> submit({
    required StudyGroup group,
    required Achievement achievement,
    required String me,
    required String myName,
    required List<GradeEntry> entries,
    required Uint8List proof,
  }) async {
    if (group.adminUids.length < GroupRules.minAdminsToClaim) return false;
    if (entries.length > GroupRules.maxEntries || !entries.every(GroupRules.isValidEntry)) {
      return false;
    }
    if (!GroupRules.meets(achievement, entries)) return false;
    await store.submitClaim(
      group.id,
      Claim(
        claimantUid: me,
        claimantName: myName,
        achievementId: achievement.id,
        entries: entries,
        computedAvg: GroupRules.weightedAverage(entries)!,
        createdAt: _clock(),
      ),
      proof,
    );
    return true;
  }

  Future<void> approve(StudyGroup group, Claim claim, Achievement achievement, String me) =>
      store.approve(group, claim, achievement, reviewer: me, cardExpiresAt: _clock().add(cardLife));

  /// The title that shows on the profile with its item on. Wearing one takes off the others with
  /// the same item.
  Future<void> wear(String me, EarnedTitle title, bool worn, List<EarnedTitle> all) async {
    if (worn) {
      for (final other in all) {
        if (other.id != title.id && other.worn && other.itemId == title.itemId) {
          await store.setWorn(me, other.id, false);
        }
      }
    }
    await store.setWorn(me, title.id, worn);
  }

  static Future<void> _ifThere(Future<void> Function() delete) async {
    try {
      await delete();
    } on FriendsDenied {
      // The rules refuse deleting what does not exist.
    }
  }

  /// "Xoá tài khoản": removes what this student wrote and holds in groups. An only admin hands the
  /// group to its longest member first.
  Future<void> eraseAll(String me) async {
    final List<String> ids;
    try {
      ids = await store.myGroupIds(me);
    } on FriendsDenied {
      // Rules without groups: nothing of a group can have been written.
      return;
    }
    for (final gid in ids) {
      final group = await store.group(gid);
      if (group == null) continue;
      for (final claim in await store.myClaims(gid, me)) {
        await store.deleteClaim(gid, claim.id);
      }
      for (final award in await store.awards(gid, limit: GroupRules.maxMembers)) {
        if (award.uid == me) await store.deleteAward(gid, award.id);
      }
      if (group.memberCount > 1 && group.isAdmin(me) && group.adminUids.length == 1) {
        final other = (await store.members(gid)).firstWhere((m) => m.uid != me);
        await store.addAdmin(gid, other.uid);
      }
      await leave(gid, me);
    }
    for (final title in await store.titles(me)) {
      // Also what stayed in a group left earlier; it may already be gone.
      final id = '${me}_${title.achievementId}';
      await _ifThere(() => store.deleteClaim(title.groupId, id));
      await _ifThere(() => store.deleteAward(title.groupId, id));
      await store.deleteTitle(me, title.id);
    }
    for (final card in await store.ownCards(me)) {
      await store.deleteCard(card.id);
    }
    for (final invite in await store.invitesFor(me)) {
      await store.deleteInvite(invite.groupId, me);
    }
  }
}
