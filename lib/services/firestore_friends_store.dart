// 6.4 Bạn bè trên Cloud Firestore (spec 034, data-model.md, contracts/firestore-rules.md). Together
// with firestore_remote_store.dart the only files that import cloud_firestore. A refusal by the
// rules is [FriendsDenied], never a sign-in problem (research.md R1). Offline cache stays off
// (FirestoreRemoteStore.configure); every call times out after 15 s.
import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/date_utils.dart';
import '../data/models/friends.dart';
import '../data/models/milestone.dart';
import '../data/models/term.dart' show readDate;
import 'auth_service.dart';
import 'friends_store.dart';
import 'remote_store.dart';

typedef _Data = Map<String, dynamic>;

class FirestoreFriendsStore implements FriendsStore {
  static const Duration _timeout = Duration(seconds: 15);

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<_Data> _consent(String uid) => _db.collection('friendPrivate').doc(uid);
  DocumentReference<_Data> _profile(String uid) => _db.collection('shareProfiles').doc(uid);
  DocumentReference<_Data> _username(String name) => _db.collection('usernames').doc(name);
  DocumentReference<_Data> _code(String code) => _db.collection('inviteCodes').doc(code);
  DocumentReference<_Data> _pair(String a, String b) =>
      _db.collection('friendships').doc(a.compareTo(b) <= 0 ? '${a}_$b' : '${b}_$a');
  CollectionReference<_Data> _blocks(String uid) =>
      _db.collection('blocks').doc(uid).collection('blocked');
  CollectionReference<_Data> get _photos => _db.collection('photos');
  DocumentReference<_Data> _image(String id) => _photos.doc(id).collection('blob').doc('image');
  CollectionReference<_Data> _reactions(String id) => _photos.doc(id).collection('reactions');
  CollectionReference<_Data> _reacted(String uid) =>
      _db.collection('reactionsGiven').doc(uid).collection('items');
  CollectionReference<_Data> _milestones(String uid) =>
      _db.collection('publicMilestones').doc(uid).collection('items');
  CollectionReference<_Data> get _requests => _db.collection('confirmRequests');
  CollectionReference<_Data> get _reports => _db.collection('reports');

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

  /// A pending server time reads as now.
  static DateTime _time(Object? value) => value is Timestamp ? value.toDate() : DateTime.now();

  static Timestamp _stamp(DateTime time) => Timestamp.fromDate(time);

  static MilestoneCategory _category(Object? value) =>
      MilestoneCategory.values.asNameMap()[value] ?? MilestoneCategory.personal;

  static ShareProfile _toProfile(String uid, _Data data) => ShareProfile(
    uid: uid,
    shareName: data['shareName'] as String? ?? '',
    username: data['username'] as String? ?? '',
    inviteCode: data['inviteCode'] as String? ?? '',
    mascot: data['mascot'] as String? ?? 'gret',
    style: data['style'] as String? ?? '',
    worn: {
      for (final entry in (data['worn'] as Map<dynamic, dynamic>? ?? const {}).entries)
        '${entry.key}': '${entry.value}',
    },
  );

  static _Data _profileData(ShareProfile profile) => {
    'shareName': profile.shareName,
    'username': profile.username,
    'inviteCode': profile.inviteCode,
    'mascot': profile.mascot,
    'style': profile.style,
    'worn': profile.worn,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  @override
  Future<FriendAccount?> loadAccount(String uid) => _call(() async {
    final consent = (await _consent(uid).get()).data();
    if (consent == null) return null;
    final profile = (await _profile(uid).get()).data();
    if (profile == null) return null;
    return FriendAccount(profile: _toProfile(uid, profile), joinedAt: _time(consent['consentAt']));
  });

  @override
  Future<void> createAccount(ShareProfile profile) => _call(() async {
    final uid = profile.uid;
    final batch = _db.batch();
    // A consent left by an interrupted attempt is kept: the rules allow no second write.
    if (!(await _consent(uid).get()).exists) {
      batch.set(_consent(uid), {'over13': true, 'consentAt': FieldValue.serverTimestamp()});
    }
    batch
      ..set(_username(profile.username), {'uid': uid})
      ..set(_code(profile.inviteCode), {'uid': uid})
      ..set(_profile(uid), _profileData(profile));
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      await _whyRefused(profile);
      rethrow;
    }
  });

  /// Names can be looked up only after consent, so it is saved for the check and removed again.
  Future<void> _whyRefused(ShareProfile profile) async {
    final consent = _consent(profile.uid);
    if (!(await consent.get()).exists) {
      await consent.set({'over13': true, 'consentAt': FieldValue.serverTimestamp()});
    }
    final nameTaken = (await _username(profile.username).get()).exists;
    final codeTaken = (await _code(profile.inviteCode).get()).exists;
    await consent.delete();
    if (nameTaken) throw const UsernameTaken();
    if (codeTaken) throw const InviteCodeTaken();
  }

  @override
  Future<void> updateProfile(ShareProfile profile) =>
      _call(() => _profile(profile.uid).set(_profileData(profile)));

  @override
  Future<void> deleteAccountRecords(ShareProfile profile) => _call(() {
    final batch = _db.batch()
      ..delete(_username(profile.username))
      ..delete(_code(profile.inviteCode))
      ..delete(_profile(profile.uid))
      ..delete(_consent(profile.uid));
    return batch.commit();
  });

  @override
  Future<void> deleteConsent(String uid) => _call(() => _consent(uid).delete());

  @override
  Future<ShareProfile?> profile(String uid) async {
    try {
      return await _call(() async {
        final data = (await _profile(uid).get()).data();
        return data == null ? null : _toProfile(uid, data);
      });
    } on FriendsDenied {
      return null;
    }
  }

  @override
  Future<String?> uidForUsername(String username) =>
      _call(() async => (await _username(username).get()).data()?['uid'] as String?);

  @override
  Future<String?> uidForCode(String code) =>
      _call(() async => (await _code(code).get()).data()?['uid'] as String?);

  @override
  Future<List<Friendship>> friendships(String uid) => _call(() async {
    final found = await _db.collection('friendships').where('members', arrayContains: uid).get();
    return [
      for (final doc in found.docs)
        if (doc.data()['members'] case [final String a, final String b])
          Friendship(
            a: a,
            b: b,
            from: doc.data()['from'] as String? ?? a,
            status: FriendStatus.values.asNameMap()[doc.data()['status']] ?? FriendStatus.pending,
            createdAt: _time(doc.data()['createdAt']),
          ),
    ];
  });

  @override
  Future<void> requestFriend(String from, String to) => _call(
    () => _pair(from, to).set({
      'members': [from, to]..sort(),
      'from': from,
      'status': FriendStatus.pending.name,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> acceptFriend(Friendship friendship) => _call(
    () => _pair(
      friendship.low,
      friendship.high,
    ).update({'status': FriendStatus.accepted.name, 'acceptedAt': FieldValue.serverTimestamp()}),
  );

  @override
  Future<void> removeFriendship(String a, String b) => _call(() => _pair(a, b).delete());

  @override
  Future<List<BlockEntry>> blocked(String uid) => _call(() async {
    final found = await _blocks(uid).get();
    return [for (final doc in found.docs) BlockEntry(uid: doc.id, at: _time(doc.data()['at']))];
  });

  @override
  Future<void> block(String uid, String other) =>
      _call(() => _blocks(uid).doc(other).set({'at': FieldValue.serverTimestamp()}));

  @override
  Future<void> unblock(String uid, String other) => _call(() => _blocks(uid).doc(other).delete());

  static FriendPhoto _toPhoto(String id, _Data data) => FriendPhoto(
    id: id,
    owner: data['owner'] as String? ?? '',
    to: [for (final uid in data['to'] as List<dynamic>? ?? const []) '$uid'],
    label: PhotoLabel.fromMap(data),
    caption: data['caption'] as String? ?? '',
    createdAt: _time(data['createdAt']),
    expiresAt: _time(data['expiresAt']),
  );

  @override
  Future<void> createPhoto(FriendPhoto photo, Uint8List image) => _call(() {
    final batch = _db.batch()
      ..set(_photos.doc(photo.id), {
        'owner': photo.owner,
        'to': photo.to,
        ...photo.label.toMap(),
        'caption': photo.caption,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': _stamp(photo.expiresAt),
      })
      ..set(_image(photo.id), {'data': Blob(image)});
    return batch.commit();
  });

  @override
  Future<List<FriendPhoto>> photosFor(
    String owner,
    String viewer, {
    required DateTime after,
    required int limit,
  }) => _call(() async {
    final found = await _photos
        .where('owner', isEqualTo: owner)
        .where('to', arrayContains: viewer)
        .where('expiresAt', isGreaterThan: _stamp(after))
        .orderBy('expiresAt', descending: true)
        .limit(limit)
        .get();
    return [for (final doc in found.docs) _toPhoto(doc.id, doc.data())];
  });

  @override
  Future<List<FriendPhoto>> ownPhotos(String uid) => _call(() async {
    final found = await _photos.where('owner', isEqualTo: uid).get();
    return [for (final doc in found.docs) _toPhoto(doc.id, doc.data())];
  });

  @override
  Future<Uint8List?> photoImage(String photoId) => _call(() async {
    final data = (await _image(photoId).get()).data()?['data'];
    return data is Blob ? data.bytes : null;
  });

  @override
  Future<void> deletePhoto(String photoId) => _call(() async {
    final reactions = await _reactions(photoId).get();
    final batch = _db.batch();
    for (final doc in reactions.docs) {
      batch.delete(doc.reference);
    }
    batch
      ..delete(_image(photoId))
      ..delete(_photos.doc(photoId));
    await batch.commit();
  });

  static Reaction _toReaction(String viewer, _Data data) => Reaction(
    viewer: viewer,
    kind: ReactionKind.values.asNameMap()[data['kind']] ?? ReactionKind.great,
  );

  @override
  Future<List<Reaction>> reactions(String photoId) => _call(() async {
    final found = await _reactions(photoId).get();
    return [for (final doc in found.docs) _toReaction(doc.id, doc.data())];
  });

  @override
  Future<Reaction?> myReaction(String photoId, String uid) => _call(() async {
    final data = (await _reactions(photoId).doc(uid).get()).data();
    return data == null ? null : _toReaction(uid, data);
  });

  @override
  Future<void> setReaction(String photoId, String uid, ReactionKind? kind) => _call(() {
    final batch = _db.batch();
    final mine = _reactions(photoId).doc(uid);
    final listed = _reacted(uid).doc(photoId);
    if (kind == null) {
      batch
        ..delete(mine)
        ..delete(listed);
    } else {
      batch
        ..set(mine, {'kind': kind.name, 'at': FieldValue.serverTimestamp()})
        ..set(listed, {'at': FieldValue.serverTimestamp()});
    }
    return batch.commit();
  });

  @override
  Future<List<String>> reactedPhotoIds(String uid) =>
      _call(() async => [for (final doc in (await _reacted(uid).get()).docs) doc.id]);

  @override
  Future<List<PublicMilestone>> publicMilestones(String uid) => _call(() async {
    final found = await _milestones(uid).get();
    return [
      for (final doc in found.docs)
        PublicMilestone(
          id: doc.id,
          title: doc.data()['title'] as String? ?? '',
          category: _category(doc.data()['category']),
          achievedAt: readDate(doc.data()['achievedAt']) ?? DateTime(1970),
          friendConfirmed: doc.data()['friendConfirmed'] == true,
        ),
    ]..sort((a, b) => b.achievedAt.compareTo(a.achievedAt));
  });

  @override
  Future<void> putPublicMilestone(String uid, PublicMilestone milestone) => _call(
    () => _milestones(uid).doc(milestone.id).set({
      'title': milestone.title,
      'category': milestone.category.name,
      'achievedAt': dateKey(milestone.achievedAt),
      'friendConfirmed': milestone.friendConfirmed,
    }),
  );

  @override
  Future<void> removePublicMilestone(String uid, String id) =>
      _call(() => _milestones(uid).doc(id).delete());

  static ConfirmRequest _toRequest(_Data data) => ConfirmRequest(
    owner: data['owner'] as String? ?? '',
    friend: data['friend'] as String? ?? '',
    milestoneId: data['milestoneId'] as String? ?? '',
    title: data['title'] as String? ?? '',
    category: _category(data['category']),
    achievedAt: readDate(data['achievedAt']) ?? DateTime(1970),
    createdAt: _time(data['createdAt']),
    status: ConfirmStatus.values.asNameMap()[data['status']] ?? ConfirmStatus.pending,
    respondedAt: data['respondedAt'] is Timestamp ? _time(data['respondedAt']) : null,
  );

  @override
  Future<List<ConfirmRequest>> requestsBy(String owner) => _call(() async {
    final found = await _requests.where('owner', isEqualTo: owner).get();
    return [for (final doc in found.docs) _toRequest(doc.data())];
  });

  @override
  Future<List<ConfirmRequest>> requestsFor(String friend, {required String owner}) =>
      _call(() async {
        final found = await _requests
            .where('friend', isEqualTo: friend)
            .where('owner', isEqualTo: owner)
            .get();
        return [for (final doc in found.docs) _toRequest(doc.data())];
      });

  @override
  Future<void> createRequest(ConfirmRequest request) => _call(
    () => _requests.doc(request.id).set({
      'owner': request.owner,
      'friend': request.friend,
      'milestoneId': request.milestoneId,
      'title': request.title,
      'category': request.category.name,
      'achievedAt': dateKey(request.achievedAt),
      'status': ConfirmStatus.pending.name,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> answerRequest(ConfirmRequest request, {required bool confirmed}) => _call(
    () => _requests.doc(request.id).update({
      'status': (confirmed ? ConfirmStatus.confirmed : ConfirmStatus.declined).name,
      'respondedAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<void> deleteRequest(String requestId) => _call(() => _requests.doc(requestId).delete());

  @override
  Future<void> report(Report report) => _call(
    () => _reports.doc(report.id).set({
      'reporter': report.reporter,
      'target': report.target,
      'photoId': ?report.photoId,
      'reason': report.reason.wire,
      'createdAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<List<Report>> myReports(String uid) => _call(() async {
    final found = await _reports.where('reporter', isEqualTo: uid).get();
    return [
      for (final doc in found.docs)
        Report(
          id: doc.id,
          reporter: uid,
          target: doc.data()['target'] as String? ?? '',
          photoId: doc.data()['photoId'] as String?,
          reason: ReportReason.parse(doc.data()['reason']),
          createdAt: _time(doc.data()['createdAt']),
        ),
    ];
  });

  @override
  Future<void> deleteReport(String id) => _call(() => _reports.doc(id).delete());
}
