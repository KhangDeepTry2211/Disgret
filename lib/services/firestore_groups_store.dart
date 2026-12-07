// 6.4 Nhóm học trên Cloud Firestore (spec 038, ADR-0025, contracts/firestore.md). With the other
// Firestore stores the only files that import cloud_firestore. Every write the rules check
// together is one batch; counts are moved by increments, so a joiner never has to read a group it
// is not yet in.
import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/models/groups.dart';
import 'auth_service.dart';
import 'friends_store.dart' show FriendsDenied;
import 'groups_store.dart';
import 'remote_store.dart';

typedef _Data = Map<String, dynamic>;

class FirestoreGroupsStore implements GroupsStore {
  static const Duration _timeout = Duration(seconds: 15);

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<_Data> _group(String gid) => _db.collection('groups').doc(gid);
  DocumentReference<_Data> _joinCode(String gid) => _group(gid).collection('private').doc('join');
  CollectionReference<_Data> _members(String gid) => _group(gid).collection('members');
  CollectionReference<_Data> _achievements(String gid) => _group(gid).collection('achievements');
  CollectionReference<_Data> _claims(String gid) => _group(gid).collection('claims');
  DocumentReference<_Data> _proof(String gid, String cid) =>
      _claims(gid).doc(cid).collection('proof').doc('image');
  CollectionReference<_Data> _awards(String gid) => _group(gid).collection('awards');
  CollectionReference<_Data> _memberships(String uid) =>
      _db.collection('groupMemberships').doc(uid).collection('items');
  CollectionReference<_Data> get _invites => _db.collection('groupInvites');
  CollectionReference<_Data> _titles(String uid) =>
      _db.collection('titles').doc(uid).collection('items');
  CollectionReference<_Data> get _cards => _db.collection('awardCards');

  Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_timeout);
    } on TimeoutException {
      throw const RemoteUnavailable('timeout');
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') throw FriendsDenied(error.message ?? '');
      if (error.code == 'unauthenticated') throw const AuthFailure('user-token-expired');
      throw RemoteUnavailable(error.code);
    }
  }

  static DateTime _time(Object? value) => value is Timestamp ? value.toDate() : DateTime.now();
  static FieldValue get _now => FieldValue.serverTimestamp();

  static StudyGroup _toGroup(String id, _Data d) => StudyGroup(
    id: id,
    name: d['name'] as String? ?? '',
    color: GroupColor.values.asNameMap()[d['color']] ?? GroupColor.blue,
    joinMode: JoinMode.values.asNameMap()[d['joinMode']] ?? JoinMode.invite,
    ownerUid: d['ownerUid'] as String? ?? '',
    adminUids: [for (final uid in d['adminUids'] as List<dynamic>? ?? const []) uid as String],
    memberCount: (d['memberCount'] as num? ?? 0).toInt(),
  );

  static Claim _toClaim(_Data d) => Claim(
    claimantUid: d['claimantUid'] as String? ?? '',
    claimantName: d['claimantName'] as String? ?? '',
    achievementId: d['achievementId'] as String? ?? '',
    entries: [
      for (final e in d['entries'] as List<dynamic>? ?? const [])
        GradeEntry.fromMap(e as Map<dynamic, dynamic>),
    ],
    computedAvg: (d['computedAvg'] as num? ?? 0).toDouble(),
    status: ClaimStatus.parse(d['status']),
    rejectReason: RejectReason.parse(d['rejectReason']),
    createdAt: _time(d['createdAt']),
    decidedAt: d['decidedAt'] == null ? null : _time(d['decidedAt']),
  );

  static AwardCard _toCard(_Data d) => AwardCard(
    owner: d['owner'] as String? ?? '',
    ownerName: d['ownerName'] as String? ?? '',
    groupId: d['groupId'] as String? ?? '',
    groupName: d['groupName'] as String? ?? '',
    achievementId: d['achievementId'] as String? ?? '',
    title: d['title'] as String? ?? '',
    itemId: d['itemId'] as String? ?? '',
    createdAt: _time(d['createdAt']),
    expiresAt: _time(d['expiresAt']),
  );

  @override
  Future<void> createGroup(StudyGroup group, {required String founderName, required String code}) =>
      _call(() {
        final uid = group.ownerUid;
        final batch = _db.batch()
          ..set(_group(group.id), {
            'name': group.name,
            'color': group.color.name,
            'joinMode': group.joinMode.name,
            'ownerUid': uid,
            'adminUids': [uid],
            'memberCount': 1,
            'createdAt': _now,
          })
          ..set(_members(group.id).doc(uid), {'name': founderName, 'joinedAt': _now})
          ..set(_joinCode(group.id), {'code': code})
          ..set(_memberships(uid).doc(group.id), {'name': group.name, 'color': group.color.name});
        return batch.commit();
      });

  @override
  Future<StudyGroup?> group(String gid) => _call(() async {
    try {
      final data = (await _group(gid).get()).data();
      return data == null ? null : _toGroup(gid, data);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') return null;
      rethrow;
    }
  });

  @override
  Future<List<String>> myGroupIds(String uid) =>
      _call(() async => [for (final doc in (await _memberships(uid).get()).docs) doc.id]);

  @override
  Future<List<GroupMembership>> memberships(String uid) => _call(
    () async => [
      for (final doc in (await _memberships(uid).get()).docs)
        GroupMembership(
          groupId: doc.id,
          name: doc.data()['name'] as String? ?? '',
          color: GroupColor.values.asNameMap()[doc.data()['color']] ?? GroupColor.blue,
        ),
    ],
  );

  @override
  Future<DateTime?> joinedAt(String gid, String uid) => _call(() async {
    final data = (await _members(gid).doc(uid).get()).data();
    return data == null ? null : _time(data['joinedAt']);
  });

  @override
  Future<void> setMembershipLook(String uid, StudyGroup group) => _call(
    () => _memberships(uid).doc(group.id).update({'name': group.name, 'color': group.color.name}),
  );

  @override
  Future<void> join(String gid, String uid, String name, {String? code}) => _call(() {
    final batch = _db.batch()
      ..update(_group(gid), {'memberCount': FieldValue.increment(1)})
      ..set(_members(gid).doc(uid), {'name': name, 'joinedAt': _now, 'code': ?code})
      ..set(_memberships(uid).doc(gid), <String, dynamic>{});
    return batch.commit();
  });

  @override
  Future<void> leave(String gid, String uid) => _call(() {
    final batch = _db.batch()
      ..update(_group(gid), {
        'memberCount': FieldValue.increment(-1),
        'adminUids': FieldValue.arrayRemove([uid]),
      })
      ..delete(_members(gid).doc(uid))
      ..delete(_memberships(uid).doc(gid));
    return batch.commit();
  });

  @override
  Future<void> closeGroup(String gid, String uid) => _call(() async {
    // What the group set up goes first, while this student is still its admin.
    for (final doc in (await _achievements(gid).get()).docs) {
      await doc.reference.delete();
    }
    final batch = _db.batch()
      ..delete(_joinCode(gid))
      ..delete(_members(gid).doc(uid))
      ..delete(_memberships(uid).doc(gid))
      ..delete(_group(gid));
    await batch.commit();
  });

  @override
  Future<void> updateLook(StudyGroup group) => _call(
    () => _group(group.id)
        .update({'name': group.name, 'color': group.color.name, 'joinMode': group.joinMode.name}),
  );

  @override
  Future<void> addAdmin(String gid, String uid) => _call(
    () => _group(gid).update({
      'adminUids': FieldValue.arrayUnion([uid]),
    }),
  );

  @override
  Future<void> stepDown(String gid, String uid) => _call(
    () => _group(gid).update({
      'adminUids': FieldValue.arrayRemove([uid]),
    }),
  );

  @override
  Future<List<GroupMember>> members(String gid) => _call(() async {
    final docs = (await _members(gid).get()).docs;
    return [
      for (final doc in docs)
        GroupMember(
          uid: doc.id,
          name: doc.data()['name'] as String? ?? '',
          joinedAt: _time(doc.data()['joinedAt']),
        ),
    ]..sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
  });

  @override
  Future<String?> joinCode(String gid) =>
      _call(() async => (await _joinCode(gid).get()).data()?['code'] as String?);

  @override
  Future<void> invite(GroupInvite invite) => _call(
    () => _invites.doc('${invite.groupId}_${invite.uid}').set({
      'gid': invite.groupId,
      'uid': invite.uid,
      'groupName': invite.groupName,
      'createdAt': _now,
    }),
  );

  @override
  Future<List<GroupInvite>> invitesFor(String uid) => _call(() async {
    final docs = (await _invites.where('uid', isEqualTo: uid).get()).docs;
    return [
      for (final doc in docs)
        GroupInvite(
          groupId: doc.data()['gid'] as String? ?? '',
          uid: uid,
          groupName: doc.data()['groupName'] as String? ?? '',
          createdAt: _time(doc.data()['createdAt']),
        ),
    ];
  });

  @override
  Future<void> deleteInvite(String gid, String uid) =>
      _call(() => _invites.doc('${gid}_$uid').delete());

  @override
  Future<List<Achievement>> achievements(String gid) => _call(() async {
    final docs = (await _achievements(gid).get()).docs;
    return [
      for (final doc in docs)
        Achievement(
          id: doc.id,
          title: doc.data()['title'] as String? ?? '',
          type: AchievementType.parse(doc.data()['type']),
          threshold: (doc.data()['threshold'] as num? ?? 0).toDouble(),
          grade: (doc.data()['grade'] as num? ?? 0).toDouble(),
          itemId: doc.data()['itemId'] as String? ?? '',
          createdAt: _time(doc.data()['createdAt']),
        ),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  });

  @override
  Future<void> saveAchievement(String gid, Achievement achievement) => _call(
    () => _achievements(gid).doc(achievement.id).set({
      'title': achievement.title,
      'type': achievement.type.wire,
      'threshold': achievement.threshold,
      'grade': achievement.grade,
      'itemId': achievement.itemId,
      'createdAt': Timestamp.fromDate(achievement.createdAt),
    }),
  );

  @override
  Future<void> deleteAchievement(String gid, String id) =>
      _call(() => _achievements(gid).doc(id).delete());

  @override
  Future<List<Claim>> myClaims(String gid, String uid) => _call(() async {
    final docs = (await _claims(gid).where('claimantUid', isEqualTo: uid).get()).docs;
    return [for (final doc in docs) _toClaim(doc.data())];
  });

  @override
  Future<List<Claim>> pendingClaims(String gid) => _call(() async {
    final docs = (await _claims(gid).where('status', isEqualTo: 'pending').get()).docs;
    return [for (final doc in docs) _toClaim(doc.data())]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  });

  @override
  Future<void> submitClaim(String gid, Claim claim, Uint8List proof) => _call(() {
    final batch = _db.batch()
      ..set(_claims(gid).doc(claim.id), {
        'claimantUid': claim.claimantUid,
        'claimantName': claim.claimantName,
        'achievementId': claim.achievementId,
        'entries': [for (final e in claim.entries) e.toMap()],
        'computedAvg': claim.computedAvg,
        'status': ClaimStatus.pending.name,
        'createdAt': _now,
      })
      ..set(_proof(gid, claim.id), {'data': Blob(proof)});
    return batch.commit();
  });

  @override
  Future<void> withdrawClaim(String gid, Claim claim) => _call(() {
    final batch = _db.batch()
      ..update(_claims(gid).doc(claim.id), {
        'status': ClaimStatus.withdrawn.name,
        'decidedAt': _now,
      })
      ..delete(_proof(gid, claim.id));
    return batch.commit();
  });

  @override
  Future<Uint8List?> proof(String gid, String claimId) => _call(() async {
    final data = (await _proof(gid, claimId).get()).data()?['data'];
    return data is Blob ? data.bytes : null;
  });

  @override
  Future<void> approve(
    StudyGroup group,
    Claim claim,
    Achievement achievement, {
    required String reviewer,
    required DateTime cardExpiresAt,
  }) => _call(() {
    final uid = claim.claimantUid;
    final award = {'title': achievement.title, 'itemId': achievement.itemId};
    final batch = _db.batch()
      ..update(_claims(group.id).doc(claim.id), {
        'status': ClaimStatus.approved.name,
        'reviewedBy': reviewer,
        'decidedAt': _now,
      })
      ..delete(_proof(group.id, claim.id))
      ..set(_awards(group.id).doc(claim.id), {
        'uid': uid,
        'name': claim.claimantName,
        'achievementId': achievement.id,
        ...award,
        'awardedAt': _now,
      })
      ..set(_titles(uid).doc('${group.id}_${achievement.id}'), {
        'groupId': group.id,
        'groupName': group.name,
        'achievementId': achievement.id,
        ...award,
        'worn': false,
      })
      ..set(_cards.doc('${group.id}_${uid}_${achievement.id}'), {
        'owner': uid,
        'ownerName': claim.claimantName,
        'groupId': group.id,
        'groupName': group.name,
        'achievementId': achievement.id,
        ...award,
        'createdAt': _now,
        'expiresAt': Timestamp.fromDate(cardExpiresAt),
      });
    return batch.commit();
  });

  @override
  Future<void> reject(String gid, Claim claim, RejectReason reason, {required String reviewer}) =>
      _call(() {
        final batch = _db.batch()
          ..update(_claims(gid).doc(claim.id), {
            'status': ClaimStatus.rejected.name,
            'reviewedBy': reviewer,
            'rejectReason': reason.wire,
            'decidedAt': _now,
          })
          ..delete(_proof(gid, claim.id));
        return batch.commit();
      });

  @override
  Future<void> deleteClaim(String gid, String claimId) => _call(() {
    final batch = _db.batch()
      ..delete(_proof(gid, claimId))
      ..delete(_claims(gid).doc(claimId));
    return batch.commit();
  });

  @override
  Future<List<GroupAward>> awards(String gid, {required int limit}) => _call(() async {
    final docs = (await _awards(
      gid,
    ).orderBy('awardedAt', descending: true).limit(limit).get()).docs;
    return [
      for (final doc in docs)
        GroupAward(
          uid: doc.data()['uid'] as String? ?? '',
          name: doc.data()['name'] as String? ?? '',
          achievementId: doc.data()['achievementId'] as String? ?? '',
          title: doc.data()['title'] as String? ?? '',
          itemId: doc.data()['itemId'] as String? ?? '',
          awardedAt: _time(doc.data()['awardedAt']),
        ),
    ];
  });

  @override
  Future<void> deleteAward(String gid, String awardId) =>
      _call(() => _awards(gid).doc(awardId).delete());

  @override
  Future<List<EarnedTitle>> titles(String uid) => _call(() async {
    final docs = (await _titles(uid).get()).docs;
    return [
      for (final doc in docs)
        EarnedTitle(
          groupId: doc.data()['groupId'] as String? ?? '',
          groupName: doc.data()['groupName'] as String? ?? '',
          achievementId: doc.data()['achievementId'] as String? ?? '',
          title: doc.data()['title'] as String? ?? '',
          itemId: doc.data()['itemId'] as String? ?? '',
          worn: doc.data()['worn'] == true,
        ),
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  });

  @override
  Future<void> setWorn(String uid, String titleId, bool worn) =>
      _call(() => _titles(uid).doc(titleId).update({'worn': worn}));

  @override
  Future<void> deleteTitle(String uid, String titleId) =>
      _call(() => _titles(uid).doc(titleId).delete());

  @override
  Future<List<AwardCard>> cardsOf(String owner, {required DateTime after, required int limit}) =>
      _call(() async {
        final docs =
            (await _cards
                    .where('owner', isEqualTo: owner)
                    .where('expiresAt', isGreaterThan: Timestamp.fromDate(after))
                    .orderBy('expiresAt', descending: true)
                    .limit(limit)
                    .get())
                .docs;
        return [for (final doc in docs) _toCard(doc.data())];
      });

  @override
  Future<List<AwardCard>> ownCards(String uid) => _call(() async {
    final docs = (await _cards.where('owner', isEqualTo: uid).get()).docs;
    return [for (final doc in docs) _toCard(doc.data())];
  });

  @override
  Future<void> deleteCard(String cardId) => _call(() => _cards.doc(cardId).delete());
}
