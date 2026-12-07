// 6.4 Bạn bè (spec 034): the actions screens use, on top of [FriendsStore] and the phone's photo
// copies. Rules live in lib/data/friends_rules.dart. Calls throw on network problems so that a
// screen can offer a retry; a refusal for one friend's content is skipped, not shown as an error.
// Tests: test/friends_service_test.dart.
import 'dart:math';
import 'dart:typed_data';

import '../data/friends_rules.dart';
import '../data/models/friends.dart';
import '../data/models/milestone.dart';
import '../data/repositories/friend_photo_repository.dart';
import 'friends_store.dart';

enum JoinResult { ok, badName, badUsername, usernameTaken }

enum AddResult {
  sent,
  accepted,
  notFound,
  self,
  alreadyFriends,
  alreadySent,
  blocked,
  full,
  refused,
}

/// Why sending did not happen: a rule, or a picture that could not be prepared.
class SendRefused implements Exception {
  const SendRefused(this.problem);

  /// Null when the picture could not be read.
  final SendProblem? problem;
}

/// Everything the friends screens show about people.
class FriendsOverview {
  const FriendsOverview({
    required this.me,
    this.friendships = const [],
    this.profiles = const {},
    this.blocked = const [],
    this.reports = const [],
    this.asked = const [],
    this.toAnswer = const [],
  });

  final String me;
  final List<Friendship> friendships;

  /// Profiles of friends and of the other side of pending requests.
  final Map<String, ShareProfile> profiles;
  final List<BlockEntry> blocked;
  final List<Report> reports;

  /// Confirmation requests this student sent.
  final List<ConfirmRequest> asked;

  /// Open requests friends sent to this student, reported people left out.
  final List<ConfirmRequest> toAnswer;

  /// Friends not reported away.
  List<String> get friends {
    final hidden = FriendsRules.reportedPeople(reports);
    return [
      for (final uid in FriendsRules.friendIds(me, friendships))
        if (!hidden.contains(uid)) uid,
    ];
  }

  List<Friendship> get incoming {
    final hidden = FriendsRules.reportedPeople(reports);
    return [
      for (final item in FriendsRules.incoming(me, friendships))
        if (!hidden.contains(item.other(me))) item,
    ];
  }

  List<Friendship> get outgoing => FriendsRules.outgoing(me, friendships);

  String nameOf(String uid) => profiles[uid]?.shareName ?? '';
}

/// The feed as shown: the bounded page and this student's own reactions.
class FeedData {
  const FeedData(this.page, {this.mine = const {}, this.allRefused = false});

  final FeedPage page;

  /// The server refused every friend's photos: most likely the phone clock is behind (research
  /// R2), so an empty feed must not read as "nobody posted".
  final bool allRefused;

  /// Photo id → the reaction this student left.
  final Map<String, ReactionKind> mine;
}

class FriendsService {
  FriendsService({
    required this.store,
    required this.photos,
    required this.prepare,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final FriendsStore store;
  final FriendPhotoRepository photos;

  /// Makes a picture safe to send (PhotoPrep); null when it cannot be read.
  final Future<Uint8List?> Function(Uint8List) prepare;
  final DateTime Function() _clock;
  final Random _random;

  static const int _codeTries = 5;

  String _newId() =>
      '${_clock().millisecondsSinceEpoch.toRadixString(36)}-'
      '${List.generate(12, (_) => _random.nextInt(36).toRadixString(36)).join()}';

  // Joining (US1).

  Future<FriendAccount?> account(String uid) => store.loadAccount(uid);

  Future<JoinResult> join({
    required String uid,
    required String shareName,
    required String username,
    String mascot = 'gret',
    String style = '',
    Map<String, String> worn = const {},
  }) async {
    final name = shareName.trim();
    final handle = FriendsRules.normalizeUsername(username);
    if (!FriendsRules.isValidShareName(name)) return JoinResult.badName;
    if (!FriendsRules.isValidUsername(handle)) return JoinResult.badUsername;
    for (var attempt = 1; ; attempt++) {
      try {
        await store.createAccount(
          ShareProfile(
            uid: uid,
            shareName: name,
            username: handle,
            inviteCode: FriendsRules.newCode(_random),
            mascot: mascot,
            style: style,
            worn: worn,
          ),
        );
        return JoinResult.ok;
      } on UsernameTaken {
        return JoinResult.usernameTaken;
      } on InviteCodeTaken {
        if (attempt >= _codeTries) rethrow;
      }
    }
  }

  /// Changes the name friends see. False when the name is not allowed.
  Future<bool> rename(ShareProfile current, String shareName) async {
    final name = shareName.trim();
    if (!FriendsRules.isValidShareName(name)) return false;
    await store.updateProfile(current.withName(name));
    return true;
  }

  /// Keeps the Gret friends see the same as the one worn on this phone.
  Future<void> syncLook(ShareProfile current, ShareProfile wanted) async {
    if (!current.sameLook(wanted)) await store.updateProfile(wanted);
  }

  // People (US2, US6).

  Future<FriendsOverview> overview(String me) async {
    final friendships = await store.friendships(me);
    final blocked = await store.blocked(me);
    final reports = await store.myReports(me);
    final asked = await store.requestsBy(me);
    final profiles = <String, ShareProfile>{};
    for (final item in friendships) {
      final other = item.other(me);
      final profile = await store.profile(other);
      if (profile != null) profiles[other] = profile;
    }
    final friends = FriendsRules.friendIds(me, friendships).toSet()
      ..removeAll(FriendsRules.reportedPeople(reports));
    final now = _clock();
    final received = [for (final friend in friends) ...await _requestsFrom(friend, me)];
    return FriendsOverview(
      me: me,
      friendships: friendships,
      profiles: profiles,
      blocked: blocked,
      reports: reports,
      asked: asked,
      toAnswer: [
        for (final request in received)
          if (FriendsRules.isOpen(request, now)) request,
      ],
    );
  }

  /// Adds by an exact username or invite code.
  Future<AddResult> add(String me, String text) async {
    final handle = FriendsRules.normalizeUsername(text);
    final code = FriendsRules.normalizeCode(text);
    String? other;
    if (FriendsRules.isValidUsername(handle)) other = await store.uidForUsername(handle);
    if (other == null && FriendsRules.isValidCode(code)) other = await store.uidForCode(code);
    if (other == null) return AddResult.notFound;
    final friendships = await store.friendships(me);
    final blocked = await store.blocked(me);
    final decision = FriendsRules.addDecision(
      me: me,
      other: other,
      friendships: friendships,
      blocked: [for (final entry in blocked) entry.uid],
    );
    try {
      switch (decision) {
        case AddDecision.send:
          await store.requestFriend(me, other);
          return AddResult.sent;
        case AddDecision.accept:
          await store.acceptFriend(
            friendships.firstWhere((item) => item.involves(me) && item.involves(other!)),
          );
          return AddResult.accepted;
        case AddDecision.self:
          return AddResult.self;
        case AddDecision.alreadyFriends:
          return AddResult.alreadyFriends;
        case AddDecision.alreadySent:
          return AddResult.alreadySent;
        case AddDecision.blocked:
          return AddResult.blocked;
        case AddDecision.full:
          return AddResult.full;
      }
    } on FriendsDenied {
      // For example the other person blocked this one; the reason is not revealed.
      return AddResult.refused;
    }
  }

  /// False when 30 friends are reached.
  Future<bool> accept(String me, Friendship friendship) async {
    if (FriendsRules.isFull(me, await store.friendships(me))) return false;
    await store.acceptFriend(friendship);
    return true;
  }

  /// What [owner] asked [me] to confirm; nothing when one of them blocked the other.
  Future<List<ConfirmRequest>> _requestsFrom(String owner, String me) async {
    try {
      return await store.requestsFor(me, owner: owner);
    } on FriendsDenied {
      return const [];
    }
  }

  /// Closes the confirmation requests between two people. Call before blocking: afterwards the
  /// other person's requests cannot be listed.
  Future<void> _closeRequests(String me, String other) async {
    for (final request in [...await store.requestsBy(me), ...await _requestsFrom(other, me)]) {
      final between = request.owner == other || request.friend == other;
      if (between && request.status == ConfirmStatus.pending) {
        await store.deleteRequest(request.id);
      }
    }
  }

  /// Declines or cancels a request, or ends a friendship.
  Future<void> remove(String me, String other) async {
    await _closeRequests(me, other);
    await store.removeFriendship(me, other);
  }

  Future<void> block(String me, String other, {String name = ''}) async {
    await _closeRequests(me, other);
    await store.block(me, other);
    await photos.saveBlockedName(other, name);
    await store.removeFriendship(me, other);
  }

  Future<void> unblock(String me, String other) async {
    await store.unblock(me, other);
    await photos.deleteBlockedName(other);
  }

  Future<void> report(
    String me, {
    required String target,
    String? photoId,
    required ReportReason reason,
  }) => store.report(
    Report(
      id: _newId(),
      reporter: me,
      target: target,
      photoId: photoId,
      reason: reason,
      createdAt: _clock(),
    ),
  );

  // The feed (US4).

  Future<FeedData> feed(FriendsOverview overview) async {
    final me = overview.me;
    final now = _clock();
    final found = <FriendPhoto>[];
    var refused = 0;
    for (final friend in overview.friends) {
      try {
        found.addAll(
          await store.photosFor(
            friend,
            me,
            after: now.add(FriendsRules.clockMargin),
            // One more than shown, to know whether the closing card says "more than".
            limit: FriendsRules.feedLimit + 1,
          ),
        );
      } on FriendsDenied {
        // Unfriended or blocked since the overview was read.
        refused++;
      }
    }
    final page = FriendsRules.feed(
      me: me,
      photos: found,
      friends: overview.friends,
      now: now,
      reports: overview.reports,
      blocked: [for (final entry in overview.blocked) entry.uid],
    );
    await photos.pruneSeen({for (final photo in page.photos) photo.id}, now);
    final mine = <String, ReactionKind>{};
    for (final photo in page.photos) {
      try {
        final reaction = await store.myReaction(photo.id, me);
        if (reaction != null) mine[photo.id] = reaction.kind;
      } on FriendsDenied {
        // The photo went away while loading.
      }
    }
    return FeedData(
      page,
      mine: mine,
      allRefused: refused > 0 && refused == overview.friends.length,
    );
  }

  /// A friend's image, downloaded once and kept until it expires.
  Future<Uint8List?> image(FriendPhoto photo) async {
    final cached = photos.seenImage(photo.id) ?? photos.myImage(photo.id);
    if (cached != null) return cached;
    final bytes = await store.photoImage(photo.id);
    if (bytes != null) await photos.saveSeen(photo.id, bytes, photo.expiresAt);
    return bytes;
  }

  Future<void> react(String me, String photoId, ReactionKind? kind) =>
      store.setReaction(photoId, me, kind);

  /// Who reacted to an own photo.
  Future<List<Reaction>> reactionsTo(String photoId) => store.reactions(photoId);

  // Sending (US3).

  Future<int> sentToday(String me) async {
    final all = [...photos.mine(me), ...await store.ownPhotos(me)];
    return FriendsRules.sentOn(_clock(), all);
  }

  Future<FriendPhoto> send({
    required String me,
    required Uint8List picture,
    required PhotoLabel? label,
    required List<String> recipients,
    String caption = '',
  }) async {
    final problem = FriendsRules.sendProblem(
      label: label,
      recipients: recipients,
      caption: caption,
      sentToday: await sentToday(me),
    );
    if (problem != null) throw SendRefused(problem);
    final ready = await prepare(picture);
    if (ready == null) throw const SendRefused(null);
    final now = _clock();
    final photo = FriendPhoto(
      id: _newId(),
      owner: me,
      to: recipients,
      label: label!,
      caption: caption.trim(),
      createdAt: now,
      expiresAt: now.add(FriendsRules.photoLife),
    );
    await store.createPhoto(photo, ready);
    await photos.saveMine(photo, ready);
    return photo;
  }

  // My photos (US5).

  Future<void>? _tidying;

  /// FR-010: deletes expired own photos online, keeping a copy on the phone first. A call while
  /// one is running joins it, so that two never delete the same photo.
  Future<void> tidyOwnPhotos(String me) =>
      _tidying ??= _tidy(me).whenComplete(() => _tidying = null);

  Future<void> _tidy(String me) async {
    final now = _clock();
    for (final photo in await store.ownPhotos(me)) {
      if (!photo.expiredAt(now)) continue;
      try {
        if (photos.myImage(photo.id) == null) {
          final bytes = await store.photoImage(photo.id);
          if (bytes != null) await photos.saveMine(photo, bytes);
        }
        await store.deletePhoto(photo.id);
      } on FriendsDenied {
        // Already gone online: the rules cannot find it. The others still need cleaning.
      }
    }
  }

  /// Deletes the student's own confirmation requests whose friend is no longer an accepted friend
  /// (unfriended, blocked or account deleted), so they do not stay online. Only the student's own
  /// requests are touched, which the rules allow. Call after the confirmations were saved.
  Future<void> tidyRequests(String me) async {
    final friends = FriendsRules.friendIds(me, await store.friendships(me)).toSet();
    for (final request in await store.requestsBy(me)) {
      if (friends.contains(request.friend)) continue;
      try {
        await store.deleteRequest(request.id);
      } on FriendsDenied {
        // Already gone online.
      }
    }
  }

  /// Newest first: what is online and what this phone kept.
  Future<List<FriendPhoto>> myPhotos(String me) async {
    final byId = {for (final photo in photos.mine(me)) photo.id: photo};
    try {
      for (final photo in await store.ownPhotos(me)) {
        byId[photo.id] = photo;
      }
    } on Exception {
      // Offline: show the copies on the phone.
    }
    return byId.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Removes an own photo online and from this phone.
  Future<void> deleteMyPhoto(String me, String photoId) async {
    final online = await store.ownPhotos(me);
    if (online.any((photo) => photo.id == photoId)) await store.deletePhoto(photoId);
    await photos.deleteMine(photoId);
  }

  // Milestones (US5, US7).

  Future<List<PublicMilestone>> publicMilestones(String uid) => store.publicMilestones(uid);

  Future<void> showMilestone(String me, Milestone milestone) => store.putPublicMilestone(
    me,
    PublicMilestone(
      id: milestone.id,
      title: milestone.title,
      category: milestone.category,
      achievedAt: milestone.achievedAt!,
      friendConfirmed: milestone.friendConfirmedAt != null,
    ),
  );

  Future<void> hideMilestone(String me, String id) => store.removePublicMilestone(me, id);

  /// False when this milestone cannot be asked about now.
  Future<bool> askToConfirm(String me, String friend, Milestone milestone) async {
    final mine = await store.requestsBy(me);
    final now = _clock();
    if (!FriendsRules.canAsk(milestone, mine, now)) return false;
    final request = ConfirmRequest(
      owner: me,
      friend: friend,
      milestoneId: milestone.id,
      title: milestone.title,
      category: milestone.category,
      achievedAt: milestone.achievedAt!,
      createdAt: now,
    );
    // A closed request for the same milestone makes room first.
    if (mine.any((item) => item.id == request.id)) await store.deleteRequest(request.id);
    await store.createRequest(request);
    return true;
  }

  Future<void> cancelRequest(ConfirmRequest request) => store.deleteRequest(request.id);

  Future<void> answer(ConfirmRequest request, {required bool confirmed}) =>
      store.answerRequest(request, confirmed: confirmed);

  /// Milestone id → date of the confirmations not yet saved on the phone.
  Future<Map<String, DateTime>> newConfirmations(String me, List<Milestone> milestones) async =>
      FriendsRules.confirmationsToApply(await store.requestsBy(me), milestones);

  // Deleting the account (FR-011).

  /// Removes every shared record of [uid]; the consent goes last, so a failed run can be retried.
  Future<void> eraseAll(String uid) async {
    final FriendAccount? joined;
    try {
      joined = await store.loadAccount(uid);
      if (joined == null) await store.deleteConsent(uid);
    } on FriendsDenied {
      // Rules without friend sharing: nothing shared can have been written.
      return;
    }
    if (joined == null) return;
    for (final photo in await store.ownPhotos(uid)) {
      await store.deletePhoto(photo.id);
    }
    for (final photoId in await store.reactedPhotoIds(uid)) {
      await store.setReaction(photoId, uid, null);
    }
    for (final milestone in await store.publicMilestones(uid)) {
      await store.removePublicMilestone(uid, milestone.id);
    }
    final friendships = await store.friendships(uid);
    for (final request in [
      ...await store.requestsBy(uid),
      for (final friendship in friendships) ...await _requestsFrom(friendship.other(uid), uid),
    ]) {
      await store.deleteRequest(request.id);
    }
    for (final friendship in friendships) {
      await store.removeFriendship(uid, friendship.other(uid));
    }
    for (final entry in await store.blocked(uid)) {
      await store.unblock(uid, entry.uid);
    }
    for (final report in await store.myReports(uid)) {
      await store.deleteReport(report.id);
    }
    await store.deleteAccountRecords(joined.profile);
  }
}
