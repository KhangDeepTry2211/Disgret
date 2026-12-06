// 6.4 Friend sharing rules (spec 034 FR-016): names, two-way friendship, labels from saved records,
// the bounded 24-hour feed, reports, blocks and confirmation requests.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/session.dart';

void main() {
  final now = DateTime(2026, 12, 1, 15);

  Friendship pair(String a, String b, {bool accepted = true}) => Friendship(
    a: a,
    b: b,
    from: a,
    status: accepted ? FriendStatus.accepted : FriendStatus.pending,
    createdAt: now,
  );

  FriendPhoto photo(
    String id, {
    String owner = 'an',
    List<String> to = const ['me'],
    Duration age = const Duration(hours: 1),
  }) => FriendPhoto(
    id: id,
    owner: owner,
    to: to,
    label: const PhotoLabel.session(25),
    createdAt: now.subtract(age),
    expiresAt: now.subtract(age).add(FriendsRules.photoLife),
  );

  group('names', () {
    test('usernames: 3 to 20 of a-z 0-9 . _, starting with a letter', () {
      expect(FriendsRules.normalizeUsername('  @Linh.Hoc '), 'linh.hoc');
      for (final ok in ['abc', 'linh.hoc', 'a_1', 'a' * 20]) {
        expect(FriendsRules.isValidUsername(ok), isTrue, reason: ok);
      }
      for (final bad in ['ab', '1abc', '.abc', 'linh hoc', 'linh-hoc', 'lính', 'a' * 21]) {
        expect(FriendsRules.isValidUsername(bad), isFalse, reason: bad);
      }
    });

    test('invite codes avoid look-alike characters', () {
      final code = FriendsRules.newCode(Random(1));

      expect(code.length, FriendsRules.codeLength);
      expect(FriendsRules.isValidCode(code), isTrue);
      expect(FriendsRules.isValidCode('ABCD0123'), isFalse);
      expect(FriendsRules.normalizeCode(' abcd-2345 '), 'ABCD2345');
    });

    test('a share name is 1 to 30 characters', () {
      expect(FriendsRules.isValidShareName('  '), isFalse);
      expect(FriendsRules.isValidShareName('Linh'), isTrue);
      expect(FriendsRules.isValidShareName('a' * 31), isFalse);
    });
  });

  group('friendship needs both sides', () {
    test('a pending request is not a friendship', () {
      final all = [pair('me', 'an', accepted: false)];

      expect(FriendsRules.friendIds('me', all), isEmpty);
      expect(FriendsRules.friendIds('an', all), isEmpty);
      expect(FriendsRules.incoming('an', all), hasLength(1));
      expect(FriendsRules.outgoing('me', all), hasLength(1));
      expect(FriendsRules.incoming('me', all), isEmpty);
    });

    test('after accepting, each is the other\'s friend', () {
      final all = [pair('me', 'an', accepted: false).accepted()];

      expect(FriendsRules.friendIds('me', all), ['an']);
      expect(FriendsRules.friendIds('an', all), ['me']);
    });

    AddDecision decide(String other, List<Friendship> all, {List<String> blocked = const []}) =>
        FriendsRules.addDecision(me: 'me', other: other, friendships: all, blocked: blocked);

    test('sending back to someone who asked first accepts', () {
      expect(decide('an', [pair('an', 'me', accepted: false)]), AddDecision.accept);
    });

    test('self, repeated, friends already and blocked are refused', () {
      expect(decide('me', []), AddDecision.self);
      expect(decide('an', [pair('me', 'an', accepted: false)]), AddDecision.alreadySent);
      expect(decide('an', [pair('me', 'an')]), AddDecision.alreadyFriends);
      expect(decide('an', [], blocked: ['an']), AddDecision.blocked);
      expect(decide('an', []), AddDecision.send);
    });

    test('at most 30 friends', () {
      final full = [for (var i = 0; i < FriendsRules.maxFriends; i++) pair('me', 'f$i')];

      expect(decide('an', full), AddDecision.full);
      expect(decide('an', [...full, pair('an', 'me', accepted: false)]), AddDecision.full);
      expect(decide('an', full.sublist(1)), AddDecision.send);
    });
  });

  group('labels come from saved records', () {
    Session session(
      String id, {
      required Duration endedAgo,
      int seconds = 45 * 60,
      bool open = false,
    }) {
      final end = now.subtract(endedAgo);
      return Session(
        id: id,
        habitId: 'h',
        start: end.subtract(Duration(seconds: seconds)),
        end: open ? null : end,
        plannedMinutes: 45,
        focusedSeconds: seconds,
        distractionCount: 0,
      );
    }

    List<LabelOption> options(List<Session> sessions, [List<Milestone> milestones = const []]) =>
        FriendsRules.labelOptions(sessions: sessions, milestones: milestones, now: now);

    test('the minutes of the latest finished session', () {
      final found = options([
        session('old', endedAgo: const Duration(minutes: 50), seconds: 30 * 60),
        session('new', endedAgo: const Duration(minutes: 2)),
      ]);

      expect(found.single.label, const PhotoLabel.session(45));
    });

    test('only within 60 minutes and from 5 focused minutes, never a running one', () {
      expect(options([session('a', endedAgo: const Duration(minutes: 60))]), hasLength(1));
      expect(options([session('b', endedAgo: const Duration(minutes: 61))]), isEmpty);
      expect(options([session('c', endedAgo: Duration.zero, seconds: 299)]), isEmpty);
      expect(options([session('d', endedAgo: Duration.zero, seconds: 300)]), hasLength(1));
      expect(options([session('e', endedAgo: Duration.zero, open: true)]), isEmpty);
    });

    test('a milestone achieved today, by category only', () {
      Milestone milestone(String id, DateTime? at) => Milestone(
        id: id,
        title: 'Đỗ IELTS của Linh',
        due: now,
        createdAt: DateTime(2026, 11),
        category: MilestoneCategory.study,
        achievedAt: at,
      );

      final found = options(const [], [
        milestone('today', DateTime(2026, 12)),
        milestone('yesterday', DateTime(2026, 11, 30)),
        milestone('open', null),
      ]);

      expect(found.single.milestoneId, 'today');
      expect(found.single.label, const PhotoLabel.milestone(MilestoneCategory.study));
      expect(found.single.label.toMap().values, isNot(contains('Đỗ IELTS của Linh')));
    });

    test('nothing recent, nothing to post', () {
      expect(options(const []), isEmpty);
      expect(
        FriendsRules.sendProblem(label: null, recipients: ['an'], caption: '', sentToday: 0),
        SendProblem.noLabel,
      );
    });
  });

  test('sending needs a recipient, a short caption and fewer than 10 photos today', () {
    SendProblem? problem({List<String> to = const ['an'], String caption = '', int sent = 0}) =>
        FriendsRules.sendProblem(
          label: const PhotoLabel.session(10),
          recipients: to,
          caption: caption,
          sentToday: sent,
        );

    expect(problem(), isNull);
    expect(problem(to: []), SendProblem.noRecipient);
    expect(problem(caption: 'a' * 80), isNull);
    expect(problem(caption: 'a' * 81), SendProblem.captionTooLong);
    expect(problem(sent: 9), isNull);
    expect(problem(sent: 10), SendProblem.dailyLimit);
    // The same photo online and on the phone counts once; yesterday's does not count.
    expect(
      FriendsRules.sentOn(now, [
        photo('a'),
        photo('a'),
        photo('b', age: const Duration(hours: 20)),
      ]),
      1,
    );
  });

  group('the feed', () {
    FeedPage feed(
      List<FriendPhoto> photos, {
      List<String> friends = const ['an', 'binh'],
      List<Report> reports = const [],
      List<String> blocked = const [],
    }) => FriendsRules.feed(
      me: 'me',
      photos: photos,
      friends: friends,
      now: now,
      reports: reports,
      blocked: blocked,
    );

    List<String> ids(FeedPage page) => [for (final item in page.photos) item.id];

    test('hides photos from 24 hours on', () {
      final page = feed([
        photo('fresh', age: const Duration(hours: 23, minutes: 59)),
        photo('edge', age: const Duration(hours: 24)),
        photo('old', age: const Duration(days: 3)),
      ]);

      expect(ids(page), ['fresh']);
    });

    test('shows only friends\' photos sent to me, newest first', () {
      final page = feed([
        photo('older', age: const Duration(hours: 5)),
        photo('newer', owner: 'binh'),
        photo('stranger', owner: 'la'),
        photo('not-for-me', to: ['binh']),
      ]);

      expect(ids(page), ['newer', 'older']);
    });

    test('at most 20, and says there were more', () {
      List<FriendPhoto> many(int count) => [
        for (var i = 0; i < count; i++) photo('p$i', age: Duration(minutes: i + 1)),
      ];

      expect(feed(many(20)).photos, hasLength(20));
      expect(feed(many(20)).more, isFalse);
      expect(feed(many(25)).photos, hasLength(FriendsRules.feedLimit));
      expect(feed(many(25)).more, isTrue);
      expect(feed(many(25)).photos.first.id, 'p0');
    });

    test('a reported photo or person and a blocked person disappear at once', () {
      final photos = [photo('a'), photo('b'), photo('c', owner: 'binh')];
      Report report(String target, [String? photoId]) => Report(
        id: 'r',
        reporter: 'me',
        target: target,
        photoId: photoId,
        reason: ReportReason.other,
        createdAt: now,
      );

      expect(ids(feed(photos, reports: [report('an', 'a')])), ['b', 'c']);
      expect(ids(feed(photos, reports: [report('an')])), ['c']);
      expect(ids(feed(photos, blocked: ['binh'])), ['a', 'b']);
    });
  });

  group('confirmation requests', () {
    final achieved = Milestone(
      id: 'm1',
      title: 'Chạy 5 km',
      due: now,
      createdAt: DateTime(2026, 11),
      achievedAt: DateTime(2026, 11, 20),
    );

    ConfirmRequest request({
      Duration age = Duration.zero,
      ConfirmStatus status = ConfirmStatus.pending,
    }) => ConfirmRequest(
      owner: 'me',
      friend: 'an',
      milestoneId: 'm1',
      title: achieved.title,
      category: achieved.category,
      achievedAt: achieved.achievedAt!,
      createdAt: now.subtract(age),
      status: status,
      respondedAt: status == ConfirmStatus.pending ? null : now,
    );

    test('open for 7 days', () {
      expect(FriendsRules.isOpen(request(age: const Duration(days: 6)), now), isTrue);
      expect(FriendsRules.isOpen(request(age: const Duration(days: 7)), now), isFalse);
      expect(FriendsRules.isOpen(request(status: ConfirmStatus.declined), now), isFalse);
    });

    test('one at a time; again after a refusal or expiry; never after a confirmation', () {
      bool canAsk(List<ConfirmRequest> mine) => FriendsRules.canAsk(achieved, mine, now);

      expect(canAsk([]), isTrue);
      expect(canAsk([request()]), isFalse);
      expect(canAsk([request(age: const Duration(days: 8))]), isTrue);
      expect(canAsk([request(status: ConfirmStatus.declined)]), isTrue);
      expect(canAsk([request(status: ConfirmStatus.confirmed)]), isFalse);
      expect(FriendsRules.canAsk(achieved.confirmedByFriend(now), [], now), isFalse);
    });

    test('a confirmation is applied once', () {
      final confirmed = [request(status: ConfirmStatus.confirmed)];

      expect(FriendsRules.confirmationsToApply(confirmed, [achieved]), {'m1': DateTime(2026, 12)});
      expect(
        FriendsRules.confirmationsToApply(confirmed, [achieved.confirmedByFriend(now)]),
        isEmpty,
      );
      expect(FriendsRules.confirmationsToApply([request()], [achieved]), isEmpty);
    });
  });
}
