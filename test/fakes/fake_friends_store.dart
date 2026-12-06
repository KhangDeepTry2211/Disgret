// 6.4 The shared friend records in memory for tests (spec 034): one backend, one store per signed-in
// student, refusing what firestore.rules refuses. The rules themselves are tested in
// test/firestore_rules/.
import 'dart:typed_data';

import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/services/friends_store.dart';
import 'package:focus_app/services/remote_store.dart';

class FakeFriendsBackend {
  FakeFriendsBackend({DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  final DateTime Function() clock;

  final Map<String, DateTime> consent = {};
  final Map<String, ShareProfile> profiles = {};
  final Map<String, String> usernames = {};
  final Map<String, String> codes = {};
  final Map<String, Friendship> friendships = {};
  final Map<String, Map<String, DateTime>> blocks = {};
  final Map<String, FriendPhoto> photos = {};
  final Map<String, Uint8List> images = {};
  final Map<String, Map<String, ReactionKind>> reactions = {};
  final Map<String, Set<String>> reacted = {};
  final Map<String, Map<String, PublicMilestone>> milestones = {};
  final Map<String, ConfirmRequest> requests = {};
  final Map<String, Report> reports = {};

  /// Every call fails as if there were no network.
  bool offline = false;

  /// How many images were downloaded.
  int imageReads = 0;

  bool isBlocked(String a, String b) =>
      (blocks[a]?.containsKey(b) ?? false) || (blocks[b]?.containsKey(a) ?? false);

  bool areFriends(String a, String b) =>
      friendships[FriendsRules.pairId(a, b)]?.status == FriendStatus.accepted && !isBlocked(a, b);

  /// A student who already joined, for tests.
  ShareProfile addStudent(String uid, {String? name, String? username, String? code}) {
    final profile = ShareProfile(
      uid: uid,
      shareName: name ?? uid,
      username: username ?? '$uid.hoc',
      inviteCode: code ?? 'CODE${uid.toUpperCase()}2222'.substring(0, 8),
    );
    consent[uid] = clock();
    profiles[uid] = profile;
    usernames[profile.username] = uid;
    codes[profile.inviteCode] = uid;
    return profile;
  }

  void makeFriends(String a, String b) {
    friendships[FriendsRules.pairId(a, b)] = Friendship(
      a: a,
      b: b,
      from: a,
      status: FriendStatus.accepted,
      createdAt: clock(),
    );
  }
}

class FakeFriendsStore implements FriendsStore {
  FakeFriendsStore(this.db, String uid) : _who = (() => uid);

  /// Acts as whoever is signed in on the fake backend.
  FakeFriendsStore.following(this.db, String Function() who) : _who = who;

  final FakeFriendsBackend db;
  final String Function() _who;

  /// The signed-in student this store acts as.
  String get me => _who();

  void _online() {
    if (db.offline) throw const RemoteUnavailable('offline');
  }

  void _require(bool allowed) {
    _online();
    if (!allowed) throw const FriendsDenied();
  }

  bool _canSee(FriendPhoto photo) =>
      photo.owner == me ||
      (photo.to.contains(me) &&
          db.areFriends(me, photo.owner) &&
          photo.expiresAt.isAfter(db.clock()));

  @override
  Future<FriendAccount?> loadAccount(String uid) async {
    _require(uid == me);
    final at = db.consent[uid];
    final profile = db.profiles[uid];
    return at == null || profile == null ? null : FriendAccount(profile: profile, joinedAt: at);
  }

  @override
  Future<void> createAccount(ShareProfile profile) async {
    _require(profile.uid == me);
    if (db.usernames.containsKey(profile.username)) throw const UsernameTaken();
    if (db.codes.containsKey(profile.inviteCode)) throw const InviteCodeTaken();
    db.consent[me] = db.clock();
    db.profiles[me] = profile;
    db.usernames[profile.username] = me;
    db.codes[profile.inviteCode] = me;
  }

  @override
  Future<void> updateProfile(ShareProfile profile) async {
    _require(profile.uid == me && db.consent.containsKey(me));
    db.profiles[me] = profile;
  }

  @override
  Future<void> deleteAccountRecords(ShareProfile profile) async {
    _require(profile.uid == me);
    db.usernames.remove(profile.username);
    db.codes.remove(profile.inviteCode);
    db.profiles.remove(me);
    db.consent.remove(me);
  }

  @override
  Future<void> deleteConsent(String uid) async {
    _require(uid == me);
    db.consent.remove(me);
  }

  @override
  Future<ShareProfile?> profile(String uid) async {
    _online();
    final pair = db.friendships[FriendsRules.pairId(me, uid)];
    return uid == me || (pair != null && !db.isBlocked(me, uid)) ? db.profiles[uid] : null;
  }

  @override
  Future<String?> uidForUsername(String username) async {
    _require(db.consent.containsKey(me));
    return db.usernames[username];
  }

  @override
  Future<String?> uidForCode(String code) async {
    _require(db.consent.containsKey(me));
    return db.codes[code];
  }

  @override
  Future<List<Friendship>> friendships(String uid) async {
    _require(uid == me);
    return [
      for (final item in db.friendships.values)
        if (item.involves(me)) item,
    ];
  }

  @override
  Future<void> requestFriend(String from, String to) async {
    final id = FriendsRules.pairId(from, to);
    _require(
      from == me &&
          db.consent.containsKey(me) &&
          db.consent.containsKey(to) &&
          !db.isBlocked(from, to) &&
          !db.friendships.containsKey(id),
    );
    db.friendships[id] = Friendship(a: from, b: to, from: from, createdAt: db.clock());
  }

  @override
  Future<void> acceptFriend(Friendship friendship) async {
    final id = FriendsRules.pairId(friendship.low, friendship.high);
    final stored = db.friendships[id];
    _require(
      stored != null &&
          stored.status == FriendStatus.pending &&
          stored.involves(me) &&
          stored.from != me &&
          !db.isBlocked(stored.low, stored.high),
    );
    db.friendships[id] = stored!.accepted();
  }

  @override
  Future<void> removeFriendship(String a, String b) async {
    _require(a == me || b == me);
    db.friendships.remove(FriendsRules.pairId(a, b));
  }

  @override
  Future<List<BlockEntry>> blocked(String uid) async {
    _require(uid == me);
    return [
      for (final entry in (db.blocks[me] ?? const <String, DateTime>{}).entries)
        BlockEntry(uid: entry.key, at: entry.value),
    ];
  }

  @override
  Future<void> block(String uid, String other) async {
    _require(uid == me);
    db.blocks.putIfAbsent(me, () => {})[other] = db.clock();
  }

  @override
  Future<void> unblock(String uid, String other) async {
    _require(uid == me);
    db.blocks[me]?.remove(other);
  }

  @override
  Future<void> createPhoto(FriendPhoto photo, Uint8List image) async {
    _require(
      photo.owner == me &&
          db.consent.containsKey(me) &&
          photo.to.isNotEmpty &&
          photo.to.length <= FriendsRules.maxFriends &&
          photo.caption.length <= FriendsRules.captionMax &&
          image.length <= 204800,
    );
    db.photos[photo.id] = photo;
    db.images[photo.id] = image;
  }

  @override
  Future<List<FriendPhoto>> photosFor(
    String owner,
    String viewer, {
    required DateTime after,
    required int limit,
  }) async {
    _require(viewer == me && db.areFriends(me, owner));
    final found = [
      for (final photo in db.photos.values)
        if (photo.owner == owner && photo.to.contains(me) && photo.expiresAt.isAfter(after)) photo,
    ]..sort((a, b) => b.expiresAt.compareTo(a.expiresAt));
    return found.take(limit).toList();
  }

  @override
  Future<List<FriendPhoto>> ownPhotos(String uid) async {
    _require(uid == me);
    return [
      for (final photo in db.photos.values)
        if (photo.owner == me) photo,
    ];
  }

  @override
  Future<Uint8List?> photoImage(String photoId) async {
    final photo = db.photos[photoId];
    _require(photo != null && _canSee(photo));
    db.imageReads++;
    return db.images[photoId];
  }

  @override
  Future<void> deletePhoto(String photoId) async {
    _require(db.photos[photoId]?.owner == me);
    db.photos.remove(photoId);
    db.images.remove(photoId);
    db.reactions.remove(photoId);
  }

  @override
  Future<List<Reaction>> reactions(String photoId) async {
    _require(db.photos[photoId]?.owner == me);
    return [
      for (final entry in (db.reactions[photoId] ?? const <String, ReactionKind>{}).entries)
        Reaction(viewer: entry.key, kind: entry.value),
    ];
  }

  @override
  Future<Reaction?> myReaction(String photoId, String uid) async {
    _require(uid == me);
    final kind = db.reactions[photoId]?[me];
    return kind == null ? null : Reaction(viewer: me, kind: kind);
  }

  @override
  Future<void> setReaction(String photoId, String uid, ReactionKind? kind) async {
    _require(uid == me);
    if (kind == null) {
      db.reactions[photoId]?.remove(me);
      db.reacted[me]?.remove(photoId);
      return;
    }
    final photo = db.photos[photoId];
    _require(photo != null && photo.owner != me && _canSee(photo));
    db.reactions.putIfAbsent(photoId, () => {})[me] = kind;
    db.reacted.putIfAbsent(me, () => {}).add(photoId);
  }

  @override
  Future<List<String>> reactedPhotoIds(String uid) async {
    _require(uid == me);
    return [...?db.reacted[me]];
  }

  @override
  Future<List<PublicMilestone>> publicMilestones(String uid) async {
    _require(uid == me || db.areFriends(me, uid));
    return [...?db.milestones[uid]?.values];
  }

  @override
  Future<void> putPublicMilestone(String uid, PublicMilestone milestone) async {
    _require(uid == me && db.consent.containsKey(me));
    db.milestones.putIfAbsent(me, () => {})[milestone.id] = milestone;
  }

  @override
  Future<void> removePublicMilestone(String uid, String id) async {
    _require(uid == me);
    db.milestones[me]?.remove(id);
  }

  @override
  Future<List<ConfirmRequest>> requestsBy(String owner) async {
    _require(owner == me);
    return [
      for (final request in db.requests.values)
        if (request.owner == me) request,
    ];
  }

  @override
  Future<List<ConfirmRequest>> requestsFor(String friend, {required String owner}) async {
    _require(friend == me && !db.isBlocked(me, owner));
    return [
      for (final request in db.requests.values)
        if (request.friend == me && request.owner == owner) request,
    ];
  }

  @override
  Future<void> createRequest(ConfirmRequest request) async {
    _require(
      request.owner == me &&
          db.areFriends(me, request.friend) &&
          request.status == ConfirmStatus.pending &&
          !db.requests.containsKey(request.id),
    );
    db.requests[request.id] = request;
  }

  @override
  Future<void> answerRequest(ConfirmRequest request, {required bool confirmed}) async {
    final stored = db.requests[request.id];
    _require(
      stored != null &&
          stored.friend == me &&
          db.areFriends(me, stored.owner) &&
          FriendsRules.isOpen(stored, db.clock()),
    );
    db.requests[request.id] = stored!.answered(confirmed, db.clock());
  }

  @override
  Future<void> deleteRequest(String requestId) async {
    final stored = db.requests[requestId];
    _require(stored != null && (stored.owner == me || stored.friend == me));
    db.requests.remove(requestId);
  }

  @override
  Future<void> report(Report report) async {
    _require(report.reporter == me);
    db.reports[report.id] = report;
  }

  @override
  Future<List<Report>> myReports(String uid) async {
    _require(uid == me);
    return [
      for (final report in db.reports.values)
        if (report.reporter == me) report,
    ];
  }

  @override
  Future<void> deleteReport(String id) async {
    _require(db.reports[id]?.reporter == me);
    db.reports.remove(id);
  }
}
