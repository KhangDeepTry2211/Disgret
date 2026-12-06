// 6.4 Luật Bạn bè (spec 034, ADR-0019, ADR-0018 amendment 1): pure rules for names, friendship,
// labels, the bounded feed, reports and confirmations. No Hive, no Firebase.
// Tests: test/friends_rules_test.dart.
import 'dart:math';

import 'date_utils.dart';
import 'models/friends.dart';
import 'models/milestone.dart';
import 'models/session.dart';

/// What pressing "send request" on another account should do.
enum AddDecision { send, accept, self, alreadyFriends, alreadySent, blocked, full }

/// Why a photo cannot be sent yet.
enum SendProblem { noLabel, noRecipient, captionTooLong, dailyLimit }

/// A label the student can pick, with the milestone it came from.
class LabelOption {
  const LabelOption(this.label, {this.milestoneId});

  final PhotoLabel label;
  final String? milestoneId;
}

/// The bounded feed: at most [FriendsRules.feedLimit] photos; [more] says some were left out.
class FeedPage {
  const FeedPage(this.photos, {this.more = false});

  final List<FriendPhoto> photos;
  final bool more;
}

class FriendsRules {
  FriendsRules._();

  static const int maxFriends = 30;
  static const int feedLimit = 20;
  static const int dailySendLimit = 10;
  static const int captionMax = 80;
  static const int shareNameMax = 30;
  static const Duration photoLife = Duration(hours: 24);

  /// A session label is offered this long after the session ended.
  static const Duration labelWindow = Duration(minutes: 60);
  static const int minFocusMinutes = 5;
  static const Duration requestLife = Duration(days: 7);

  /// The feed asks for photos expiring later than now plus this, so that the server can accept
  /// the question even when the phone clock is a little behind (research.md R2).
  static const Duration clockMargin = Duration(minutes: 5);

  static final RegExp _username = RegExp(r'^[a-z][a-z0-9._]{2,19}$');

  /// Without 0, O, 1 and I, which look alike.
  static const String codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int codeLength = 8;

  static String normalizeUsername(String text) {
    final trimmed = text.trim().toLowerCase();
    return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
  }

  static bool isValidUsername(String username) => _username.hasMatch(username);

  static bool isValidShareName(String name) {
    final length = name.trim().length;
    return length >= 1 && length <= shareNameMax;
  }

  static String normalizeCode(String text) => text.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');

  static bool isValidCode(String code) =>
      code.length == codeLength && code.split('').every(codeAlphabet.contains);

  static String newCode(Random random) =>
      List.generate(codeLength, (_) => codeAlphabet[random.nextInt(codeAlphabet.length)]).join();

  static String pairId(String a, String b) => a.compareTo(b) <= 0 ? '${a}_$b' : '${b}_$a';

  // Friendship: both sides must agree (FR-003).

  static List<String> friendIds(String me, Iterable<Friendship> all) => [
    for (final item in all)
      if (item.status == FriendStatus.accepted && item.involves(me)) item.other(me),
  ];

  static List<Friendship> incoming(String me, Iterable<Friendship> all) => [
    for (final item in all)
      if (item.status == FriendStatus.pending && item.involves(me) && item.from != me) item,
  ];

  static List<Friendship> outgoing(String me, Iterable<Friendship> all) => [
    for (final item in all)
      if (item.status == FriendStatus.pending && item.from == me) item,
  ];

  static bool isFull(String me, Iterable<Friendship> all) =>
      friendIds(me, all).length >= maxFriends;

  static AddDecision addDecision({
    required String me,
    required String other,
    required Iterable<Friendship> friendships,
    Iterable<String> blocked = const [],
  }) {
    if (me == other) return AddDecision.self;
    if (blocked.contains(other)) return AddDecision.blocked;
    final existing = friendships.where((item) => item.involves(me) && item.involves(other));
    if (existing.isNotEmpty) {
      final item = existing.first;
      if (item.status == FriendStatus.accepted) return AddDecision.alreadyFriends;
      if (item.from == me) return AddDecision.alreadySent;
      // The other person asked first: sending back accepts.
      return isFull(me, friendships) ? AddDecision.full : AddDecision.accept;
    }
    return isFull(me, friendships) ? AddDecision.full : AddDecision.send;
  }

  // Labels come from saved records only (FR-006).

  static List<LabelOption> labelOptions({
    required Iterable<Session> sessions,
    required Iterable<Milestone> milestones,
    required DateTime now,
  }) {
    final recent = [
      for (final session in sessions)
        if (session.end != null &&
            !session.end!.isAfter(now) &&
            now.difference(session.end!) <= labelWindow &&
            session.focusedSeconds >= minFocusMinutes * 60)
          session,
    ]..sort((a, b) => b.end!.compareTo(a.end!));
    final today = dateOnly(now);
    return [
      if (recent.isNotEmpty) LabelOption(PhotoLabel.session(recent.first.focusedSeconds ~/ 60)),
      for (final milestone in milestones)
        if (milestone.achievedAt != null && dateOnly(milestone.achievedAt!) == today)
          LabelOption(PhotoLabel.milestone(milestone.category), milestoneId: milestone.id),
    ];
  }

  // Sending.

  static int sentOn(DateTime day, Iterable<FriendPhoto> mine) => {
    for (final photo in mine)
      if (dateOnly(photo.createdAt) == dateOnly(day)) photo.id,
  }.length;

  static SendProblem? sendProblem({
    required PhotoLabel? label,
    required Iterable<String> recipients,
    required String caption,
    required int sentToday,
  }) {
    if (sentToday >= dailySendLimit) return SendProblem.dailyLimit;
    if (label == null) return SendProblem.noLabel;
    if (recipients.isEmpty) return SendProblem.noRecipient;
    if (caption.trim().length > captionMax) return SendProblem.captionTooLong;
    return null;
  }

  // Reports hide content from the reporter at once (FR-012).

  static Set<String> reportedPhotos(Iterable<Report> reports) => {
    for (final report in reports)
      if (report.photoId != null) report.photoId!,
  };

  static Set<String> reportedPeople(Iterable<Report> reports) => {
    for (final report in reports)
      if (report.photoId == null) report.target,
  };

  // The feed (FR-008): friends' unexpired photos, newest first, bounded.

  static FeedPage feed({
    required String me,
    required Iterable<FriendPhoto> photos,
    required Iterable<String> friends,
    required DateTime now,
    Iterable<Report> reports = const [],
    Iterable<String> blocked = const [],
  }) {
    final allowed = friends.toSet()
      ..removeAll(blocked)
      ..removeAll(reportedPeople(reports));
    final hidden = reportedPhotos(reports);
    final byId = {
      for (final photo in photos)
        if (allowed.contains(photo.owner) &&
            photo.to.contains(me) &&
            !photo.expiredAt(now) &&
            !hidden.contains(photo.id))
          photo.id: photo,
    };
    final sorted = byId.values.toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return FeedPage(sorted.take(feedLimit).toList(), more: sorted.length > feedLimit);
  }

  // Milestone confirmation (ADR-0018 amendment 1).

  static bool isOpen(ConfirmRequest request, DateTime now) =>
      request.status == ConfirmStatus.pending && now.difference(request.createdAt) < requestLife;

  static bool canAsk(Milestone milestone, Iterable<ConfirmRequest> mine, DateTime now) =>
      milestone.isAchieved &&
      milestone.friendConfirmedAt == null &&
      mine.every(
        (request) =>
            request.milestoneId != milestone.id ||
            (request.status != ConfirmStatus.confirmed && !isOpen(request, now)),
      );

  /// Confirmations to save on the phone: milestone id → confirmation date.
  static Map<String, DateTime> confirmationsToApply(
    Iterable<ConfirmRequest> mine,
    Iterable<Milestone> milestones,
  ) {
    final waiting = {
      for (final item in milestones)
        if (item.isAchieved && item.friendConfirmedAt == null) item.id,
    };
    return {
      for (final request in mine)
        if (request.status == ConfirmStatus.confirmed && waiting.contains(request.milestoneId))
          request.milestoneId: dateOnly(request.respondedAt ?? request.createdAt),
    };
  }
}
