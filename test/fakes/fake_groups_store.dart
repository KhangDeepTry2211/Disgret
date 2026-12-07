// 6.4 The group records in memory for tests (spec 038): one backend, a store that acts as whoever
// is signed in and refuses what firestore.rules refuses. The rules themselves are tested in
// test/firestore_rules/.
import 'dart:typed_data';

import 'package:focus_app/services/remote_store.dart';
import 'package:focus_app/data/group_rules.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/services/friends_store.dart' show FriendsDenied;
import 'package:focus_app/services/groups_store.dart';

class FakeGroupsBackend {
  FakeGroupsBackend({DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  final DateTime Function() clock;

  final Map<String, StudyGroup> groups = {};
  final Map<String, Map<String, GroupMember>> members = {};
  final Map<String, String> codes = {};
  final Map<String, Map<String, Achievement>> achievements = {};

  /// Group id → claim id → claim.
  final Map<String, Map<String, Claim>> claims = {};

  /// "gid/claimId" → redacted photo.
  final Map<String, Uint8List> proofs = {};
  final Map<String, Map<String, GroupAward>> awards = {};
  final Map<String, Map<String, EarnedTitle>> titles = {};
  final Map<String, AwardCard> cards = {};
  final Map<String, GroupInvite> invites = {};

  /// No network: reads throw.
  bool offline = false;

  /// Who is an accepted friend of whom; nobody unless a test says so.
  bool Function(String a, String b)? areFriends;

  /// "uid/gid" → the name and colour copied into that student's own record.
  final Map<String, (String, GroupColor)> looks = {};

  /// A group already set up: the first of [admins] founded it.
  StudyGroup addGroup(
    String id, {
    String? name,
    required Map<String, String> people,
    required List<String> admins,
    GroupColor color = GroupColor.blue,
    JoinMode joinMode = JoinMode.link,
    List<Achievement> set = const [],
  }) {
    final group = StudyGroup(
      id: id,
      name: name ?? id,
      color: color,
      joinMode: joinMode,
      ownerUid: admins.first,
      adminUids: admins,
      memberCount: people.length,
    );
    groups[id] = group;
    codes[id] = 'CodeOf${id}abcdefgh';
    members[id] = {
      for (final entry in people.entries)
        entry.key: GroupMember(uid: entry.key, name: entry.value, joinedAt: clock()),
    };
    achievements[id] = {for (final a in set) a.id: a};
    for (final uid in people.keys) {
      looks['$uid/$id'] = (group.name, group.color);
    }
    return group;
  }

  void addClaim(String gid, Claim claim, [Uint8List? proof]) {
    (claims[gid] ??= {})[claim.id] = claim;
    if (proof != null) proofs['$gid/${claim.id}'] = proof;
  }
}

class FakeGroupsStore implements GroupsStore {
  FakeGroupsStore(this.db, this._who);

  final FakeGroupsBackend db;
  final String Function() _who;

  String get me => _who();

  Never _deny(String why) => throw FriendsDenied(why);

  void _online() {
    if (db.offline) throw const RemoteUnavailable('offline');
  }

  bool _member(String gid) => db.members[gid]?.containsKey(me) ?? false;
  bool _admin(String gid) => db.groups[gid]?.isAdmin(me) ?? false;
  void _needMember(String gid) {
    if (!_member(gid)) _deny('not a member');
  }

  void _needAdmin(String gid) {
    if (!_admin(gid)) _deny('not an admin');
  }

  @override
  Future<void> createGroup(
    StudyGroup group, {
    required String founderName,
    required String code,
  }) async {
    db.groups[group.id] = group;
    db.codes[group.id] = code;
    db.members[group.id] = {me: GroupMember(uid: me, name: founderName, joinedAt: db.clock())};
    db.looks['$me/${group.id}'] = (group.name, group.color);
  }

  @override
  Future<StudyGroup?> group(String gid) async {
    _online();
    return _member(gid) ? db.groups[gid] : null;
  }

  @override
  Future<List<String>> myGroupIds(String uid) async {
    _online();
    return [
      for (final entry in db.members.entries)
        if (entry.value.containsKey(uid)) entry.key,
    ];
  }

  bool _mayRead(String uid) => uid == me || (db.areFriends?.call(me, uid) ?? false);

  @override
  Future<List<GroupMembership>> memberships(String uid) async {
    _online();
    if (!_mayRead(uid)) _deny('memberships');
    return [
      for (final entry in db.members.entries)
        if (entry.value.containsKey(uid))
          GroupMembership(
            groupId: entry.key,
            name: db.looks['$uid/${entry.key}']?.$1 ?? '',
            color: db.looks['$uid/${entry.key}']?.$2 ?? GroupColor.blue,
          ),
    ];
  }

  @override
  Future<DateTime?> joinedAt(String gid, String uid) async {
    _online();
    if (uid != me && !_member(gid)) _deny('joined');
    return db.members[gid]?[uid]?.joinedAt;
  }

  @override
  Future<void> setMembershipLook(String uid, StudyGroup group) async {
    if (uid != me) _deny('look');
    db.looks['$uid/${group.id}'] = (group.name, group.color);
  }

  @override
  Future<void> join(String gid, String uid, String name, {String? code}) async {
    final group = db.groups[gid];
    if (group == null || _member(gid)) _deny('join');
    final byLink = group.joinMode == JoinMode.link && code == db.codes[gid];
    if (!byLink && !db.invites.containsKey('${gid}_$uid')) _deny('no way in');
    if (group.memberCount >= GroupRules.maxMembers) _deny('full');
    db.members[gid]![uid] = GroupMember(uid: uid, name: name, joinedAt: db.clock());
    db.groups[gid] = group.copyWith(memberCount: group.memberCount + 1);
  }

  @override
  Future<void> leave(String gid, String uid) async {
    _needMember(gid);
    final group = db.groups[gid]!;
    final admins = [...group.adminUids]..remove(uid);
    if (admins.isEmpty) _deny('no admin left');
    db.members[gid]!.remove(uid);
    db.groups[gid] = group.copyWith(adminUids: admins, memberCount: group.memberCount - 1);
  }

  @override
  Future<void> closeGroup(String gid, String uid) async {
    _needAdmin(gid);
    if (db.groups[gid]!.memberCount != 1) _deny('not the last one');
    db.groups.remove(gid);
    db.members.remove(gid);
    db.achievements.remove(gid);
    db.codes.remove(gid);
  }

  @override
  Future<void> updateLook(StudyGroup group) async {
    _needAdmin(group.id);
    db.groups[group.id] = group;
  }

  @override
  Future<void> addAdmin(String gid, String uid) async {
    _needAdmin(gid);
    final group = db.groups[gid]!;
    if (group.adminUids.length >= GroupRules.maxAdmins || !db.members[gid]!.containsKey(uid)) {
      _deny('admin');
    }
    db.groups[gid] = group.copyWith(adminUids: [...group.adminUids, uid]);
  }

  @override
  Future<void> stepDown(String gid, String uid) async {
    _needAdmin(gid);
    final group = db.groups[gid]!;
    if (uid != me || group.adminUids.length == 1) _deny('step down');
    db.groups[gid] = group.copyWith(adminUids: [...group.adminUids]..remove(uid));
  }

  @override
  Future<List<GroupMember>> members(String gid) async {
    _needMember(gid);
    return [...db.members[gid]!.values];
  }

  @override
  Future<String?> joinCode(String gid) async {
    _needMember(gid);
    return db.codes[gid];
  }

  @override
  Future<void> invite(GroupInvite invite) async {
    _needAdmin(invite.groupId);
    db.invites['${invite.groupId}_${invite.uid}'] = invite;
  }

  @override
  Future<List<GroupInvite>> invitesFor(String uid) async {
    _online();
    return [
      for (final invite in db.invites.values)
        if (invite.uid == uid) invite,
    ];
  }

  @override
  Future<void> deleteInvite(String gid, String uid) async => db.invites.remove('${gid}_$uid');

  @override
  Future<List<Achievement>> achievements(String gid) async {
    _needMember(gid);
    return [...?db.achievements[gid]?.values];
  }

  @override
  Future<void> saveAchievement(String gid, Achievement achievement) async {
    _needAdmin(gid);
    (db.achievements[gid] ??= {})[achievement.id] = achievement;
  }

  @override
  Future<void> deleteAchievement(String gid, String id) async {
    _needAdmin(gid);
    db.achievements[gid]?.remove(id);
  }

  @override
  Future<List<Claim>> myClaims(String gid, String uid) async {
    _needMember(gid);
    return [
      for (final claim in db.claims[gid]?.values ?? const <Claim>[])
        if (claim.claimantUid == uid) claim,
    ];
  }

  @override
  Future<List<Claim>> pendingClaims(String gid) async {
    _needAdmin(gid);
    return [
      for (final claim in db.claims[gid]?.values ?? const <Claim>[])
        if (claim.status == ClaimStatus.pending) claim,
    ];
  }

  @override
  Future<void> submitClaim(String gid, Claim claim, Uint8List proof) async {
    _needMember(gid);
    final old = db.claims[gid]?[claim.id];
    if (claim.claimantUid != me ||
        db.groups[gid]!.adminUids.length < GroupRules.minAdminsToClaim ||
        old?.status == ClaimStatus.pending ||
        old?.status == ClaimStatus.approved ||
        proof.length > 307200) {
      _deny('claim');
    }
    db.addClaim(gid, claim, proof);
  }

  @override
  Future<void> withdrawClaim(String gid, Claim claim) async {
    final old = db.claims[gid]?[claim.id];
    if (old == null || old.claimantUid != me || old.status != ClaimStatus.pending) {
      _deny('withdraw');
    }
    db.claims[gid]![claim.id] = old.decided(ClaimStatus.withdrawn, db.clock());
    db.proofs.remove('$gid/${claim.id}');
  }

  @override
  Future<Uint8List?> proof(String gid, String claimId) async {
    _online();
    _needAdmin(gid);
    if (db.claims[gid]?[claimId]?.claimantUid == me) _deny('own proof');
    return db.proofs['$gid/$claimId'];
  }

  Claim _decidable(String gid, Claim claim) {
    _needAdmin(gid);
    final old = db.claims[gid]?[claim.id];
    if (old == null || old.claimantUid == me || old.status != ClaimStatus.pending) {
      _deny('decide');
    }
    db.proofs.remove('$gid/${claim.id}');
    return old;
  }

  @override
  Future<void> approve(
    StudyGroup group,
    Claim claim,
    Achievement achievement, {
    required String reviewer,
    required DateTime cardExpiresAt,
  }) async {
    final old = _decidable(group.id, claim);
    final now = db.clock();
    db.claims[group.id]![claim.id] = old.decided(ClaimStatus.approved, now);
    (db.awards[group.id] ??= {})[claim.id] = GroupAward(
      uid: claim.claimantUid,
      name: claim.claimantName,
      achievementId: achievement.id,
      title: achievement.title,
      itemId: achievement.itemId,
      awardedAt: now,
    );
    final title = EarnedTitle(
      groupId: group.id,
      groupName: group.name,
      achievementId: achievement.id,
      title: achievement.title,
      itemId: achievement.itemId,
    );
    (db.titles[claim.claimantUid] ??= {})[title.id] = title;
    final card = AwardCard(
      owner: claim.claimantUid,
      ownerName: claim.claimantName,
      groupId: group.id,
      groupName: group.name,
      achievementId: achievement.id,
      title: achievement.title,
      itemId: achievement.itemId,
      createdAt: now,
      expiresAt: cardExpiresAt,
    );
    db.cards[card.id] = card;
  }

  @override
  Future<void> reject(
    String gid,
    Claim claim,
    RejectReason reason, {
    required String reviewer,
  }) async {
    final old = _decidable(gid, claim);
    db.claims[gid]![claim.id] = old.decided(ClaimStatus.rejected, db.clock(), reason);
  }

  @override
  Future<void> deleteClaim(String gid, String claimId) async {
    if (db.claims[gid]?[claimId]?.claimantUid != me) _deny('delete claim');
    db.claims[gid]!.remove(claimId);
    db.proofs.remove('$gid/$claimId');
  }

  @override
  Future<List<GroupAward>> awards(String gid, {required int limit}) async {
    _needMember(gid);
    final list = [...?db.awards[gid]?.values]..sort((a, b) => b.awardedAt.compareTo(a.awardedAt));
    return list.take(limit).toList();
  }

  @override
  Future<void> deleteAward(String gid, String awardId) async {
    if (db.awards[gid]?[awardId]?.uid != me) _deny('delete award');
    db.awards[gid]!.remove(awardId);
  }

  @override
  Future<List<EarnedTitle>> titles(String uid) async {
    _online();
    if (!_mayRead(uid)) _deny('titles');
    return [...?db.titles[uid]?.values];
  }

  @override
  Future<void> setWorn(String uid, String titleId, bool worn) async {
    if (uid != me) _deny('wear');
    db.titles[uid]![titleId] = db.titles[uid]![titleId]!.wearing(worn);
  }

  @override
  Future<void> deleteTitle(String uid, String titleId) async => db.titles[uid]?.remove(titleId);

  @override
  Future<List<AwardCard>> cardsOf(
    String owner, {
    required DateTime after,
    required int limit,
  }) async => [
    for (final card in db.cards.values)
      if (card.owner == owner && card.expiresAt.isAfter(after)) card,
  ].take(limit).toList();

  @override
  Future<List<AwardCard>> ownCards(String uid) async => [
    for (final card in db.cards.values)
      if (card.owner == uid) card,
  ];

  @override
  Future<void> deleteCard(String cardId) async => db.cards.remove(cardId);
}
