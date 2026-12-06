// 6.4 Friend sharing actions with two students on one fake backend (spec 034 US1–US7, FR-010,
// FR-011).
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/repositories/friend_photo_repository.dart';
import 'package:focus_app/services/friends_service.dart';
import 'package:focus_app/services/friends_store.dart';
import 'package:focus_app/services/remote_store.dart';
import 'package:hive/hive.dart';

import 'fakes/fake_friends_store.dart';
import 'test_helpers.dart';

/// A store whose list of own photos may be out of date, and which counts how often it is asked.
class _StaleList extends FakeFriendsStore {
  _StaleList(super.db, super.uid, this.listed);

  final List<FriendPhoto>? listed;
  int lists = 0;

  @override
  Future<List<FriendPhoto>> ownPhotos(String uid) async {
    lists++;
    return listed ?? await super.ownPhotos(uid);
  }
}

void main() {
  late DateTime now;
  late FakeFriendsBackend db;
  late FriendPhotoRepository phone;
  final picture = Uint8List.fromList([1, 2, 3]);

  FriendsService serviceFor(String uid, [FriendsStore? store]) => FriendsService(
    store: store ?? FakeFriendsStore(db, uid),
    photos: phone,
    prepare: (bytes) async => bytes,
    clock: () => now,
    random: Random(uid.hashCode),
  );

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime(2026, 12, 1, 15);
    db = FakeFriendsBackend(clock: () => now);
    phone = FriendPhotoRepository();
  });

  tearDown(() async => Hive.close());

  Future<void> join(String uid) async => expect(
    await serviceFor(uid).join(uid: uid, shareName: uid.toUpperCase(), username: '$uid.hoc'),
    JoinResult.ok,
  );

  Future<void> befriend() async {
    await join('an');
    await join('binh');
    expect(await serviceFor('an').add('an', '@binh.hoc'), AddResult.sent);
    final theirs = serviceFor('binh');
    final overview = await theirs.overview('binh');
    expect(await theirs.accept('binh', overview.incoming.single), isTrue);
  }

  Future<FriendPhoto> post(String owner, List<String> to) =>
      serviceFor(owner)
          .send(me: owner, picture: picture, label: const PhotoLabel.session(45), recipients: to);

  Future<List<String>> feedIds(String uid) async {
    final service = serviceFor(uid);
    final feed = await service.feed(await service.overview(uid));
    return [for (final photo in feed.page.photos) photo.id];
  }

  test('join saves the consent and names; a taken or bad username is refused', () async {
    await join('an');

    expect(db.consent.keys, ['an']);
    expect(db.profiles['an']!.shareName, 'AN');
    final other = serviceFor('binh');
    expect(
      await other.join(uid: 'binh', shareName: 'B', username: 'AN.hoc'),
      JoinResult.usernameTaken,
    );
    expect(await other.join(uid: 'binh', shareName: ' ', username: 'binh'), JoinResult.badName);
    expect(await other.join(uid: 'binh', shareName: 'B', username: 'b'), JoinResult.badUsername);
    expect(db.consent.keys, ['an']);
  });

  test('adding works by exact username or invite code, and needs acceptance', () async {
    await join('an');
    await join('binh');
    final mine = serviceFor('an');

    expect(await mine.add('an', 'binh'), AddResult.notFound);
    expect(await mine.add('an', 'an.hoc'), AddResult.self);
    expect(await mine.add('an', db.profiles['binh']!.inviteCode.toLowerCase()), AddResult.sent);
    expect((await mine.overview('an')).friends, isEmpty);
    // Binh sends back: that accepts.
    expect(await serviceFor('binh').add('binh', 'an.hoc'), AddResult.accepted);
    expect((await mine.overview('an')).friends, ['binh']);
  });

  test('a sent photo reaches only the chosen friend and is downloaded once', () async {
    await befriend();
    final photo = await post('an', ['binh']);
    final theirs = serviceFor('binh');

    expect(await feedIds('binh'), [photo.id]);
    expect(await theirs.image(photo), picture);
    // The sender's copy shares this test phone, so drop it to see the download cache.
    await phone.deleteMine(photo.id);
    await phone.pruneSeen({}, now);
    db.imageReads = 0;
    await theirs.image(photo);
    await theirs.image(photo);
    expect(db.imageReads, 1);
  });

  test('reactions reach the poster by name', () async {
    await befriend();
    final photo = await post('an', ['binh']);
    final theirs = serviceFor('binh');

    await theirs.react('binh', photo.id, ReactionKind.cheer);
    await theirs.react('binh', photo.id, ReactionKind.great);

    final seen = await serviceFor('an').reactionsTo(photo.id);
    expect([for (final item in seen) (item.viewer, item.kind)], [('binh', ReactionKind.great)]);
    final feed = await theirs.feed(await theirs.overview('binh'));
    expect(feed.mine, {photo.id: ReactionKind.great});
  });

  test('after 24 hours the photo leaves the feed; the owner deletes it and keeps a copy', () async {
    await befriend();
    final photo = await post('an', ['binh']);

    now = now.add(const Duration(hours: 24, minutes: 1));
    expect(await feedIds('binh'), isEmpty);
    // Still stored until the owner opens the app (the documented limitation).
    expect(db.photos, contains(photo.id));

    final mine = serviceFor('an');
    await mine.tidyOwnPhotos('an');

    expect(db.photos, isEmpty);
    expect(db.images, isEmpty);
    expect([for (final item in await mine.myPhotos('an')) item.id], [photo.id]);
    expect(phone.myImage(photo.id), picture);
    expect(phone.mine('binh'), isEmpty);
  });

  test('a photo sent from another phone is copied here before it is deleted online', () async {
    await befriend();
    final photo = await post('an', ['binh']);
    await phone.clear();

    now = now.add(const Duration(days: 2));
    await serviceFor('an').tidyOwnPhotos('an');

    expect(phone.myImage(photo.id), picture);
    expect(db.photos, isEmpty);
  });

  // Found on the emulator check (034-T027).
  test('a photo already gone online does not stop the cleanup of the others', () async {
    await befriend();
    final gone = await post('an', ['binh']);
    now = now.add(const Duration(minutes: 1));
    final other = await post('an', ['binh']);
    now = now.add(const Duration(days: 2));
    final stale = _StaleList(db, 'an', [db.photos[gone.id]!, db.photos[other.id]!]);
    db.photos.remove(gone.id);

    await serviceFor('an', stale).tidyOwnPhotos('an');

    expect(db.photos, isEmpty);
  });

  test('two cleanups at once run as one', () async {
    await befriend();
    await post('an', ['binh']);
    now = now.add(const Duration(days: 2));
    final counting = _StaleList(db, 'an', null);
    final mine = serviceFor('an', counting);

    await Future.wait([mine.tidyOwnPhotos('an'), mine.tidyOwnPhotos('an')]);
    expect(counting.lists, 1);
    // A later cleanup runs again.
    await mine.tidyOwnPhotos('an');
    expect(counting.lists, 2);
  });

  test('the owner can delete a photo at any time', () async {
    await befriend();
    final photo = await post('an', ['binh']);

    await serviceFor('an').deleteMyPhoto('an', photo.id);

    expect(db.photos, isEmpty);
    expect(await serviceFor('an').myPhotos('an'), isEmpty);
    expect(await feedIds('binh'), isEmpty);
  });

  test('the eleventh photo of a day is refused', () async {
    await befriend();
    for (var i = 0; i < FriendsRules.dailySendLimit; i++) {
      now = now.add(const Duration(seconds: 1));
      await post('an', ['binh']);
    }

    await expectLater(
      post('an', ['binh']),
      throwsA(isA<SendRefused>().having((e) => e.problem, 'problem', SendProblem.dailyLimit)),
    );
  });

  test('a report hides the photo, then the person, from the reporter only', () async {
    await befriend();
    final first = await post('an', ['binh']);
    now = now.add(const Duration(minutes: 1));
    final second = await post('an', ['binh']);
    final theirs = serviceFor('binh');

    await theirs.report('binh', target: 'an', photoId: first.id, reason: ReportReason.badPhoto);
    expect(await feedIds('binh'), [second.id]);

    await theirs.report('binh', target: 'an', reason: ReportReason.bullying);
    expect(await feedIds('binh'), isEmpty);
    expect((await theirs.overview('binh')).friends, isEmpty);
    expect(db.photos, hasLength(2));
    expect(db.reports, hasLength(2));
  });

  test('blocking ends it both ways and stops new requests; unblock does not re-add', () async {
    await befriend();
    await post('an', ['binh']);
    await post('binh', ['an']);
    final mine = serviceFor('an');

    await mine.block('an', 'binh', name: 'BINH');

    expect(await feedIds('an'), isEmpty);
    expect(await feedIds('binh'), isEmpty);
    expect(await serviceFor('binh').add('binh', 'an.hoc'), AddResult.refused);
    expect(await mine.add('an', 'binh.hoc'), AddResult.blocked);
    expect(phone.blockedName('binh'), 'BINH');
    expect(await FakeFriendsStore(db, 'binh').profile('an'), isNull);

    await mine.unblock('an', 'binh');
    expect((await mine.overview('an')).friends, isEmpty);
    expect(await mine.add('an', 'binh.hoc'), AddResult.sent);
  });

  test('a friend confirms a milestone; the owner learns the date', () async {
    await befriend();
    final milestone = Milestone(
      id: 'm1',
      title: 'Chạy 5 km',
      due: now,
      createdAt: DateTime(2026, 11),
      achievedAt: DateTime(2026, 11, 30),
    );
    final mine = serviceFor('an');
    final theirs = serviceFor('binh');

    expect(await mine.askToConfirm('an', 'binh', milestone), isTrue);
    expect(await mine.askToConfirm('an', 'binh', milestone), isFalse);
    final asked = (await theirs.overview('binh')).toAnswer.single;
    await theirs.answer(asked, confirmed: true);

    expect(await mine.newConfirmations('an', [milestone]), {'m1': DateTime(2026, 12)});
    expect(await mine.newConfirmations('an', [milestone.confirmedByFriend(now)]), isEmpty);
  });

  test('removing a friend closes the open confirmation request', () async {
    await befriend();
    final milestone = Milestone(
      id: 'm1',
      title: 'M',
      due: now,
      createdAt: DateTime(2026, 11),
      achievedAt: DateTime(2026, 11, 30),
    );
    final mine = serviceFor('an');
    await mine.askToConfirm('an', 'binh', milestone);

    await mine.remove('an', 'binh');

    expect(db.requests, isEmpty);
    expect(db.friendships, isEmpty);
  });

  test(
    'erasing removes every shared record of the account, and only reports about it stay',
    () async {
      await befriend();
      final mine = serviceFor('an');
      final theirs = serviceFor('binh');
      final photo = await post('an', ['binh']);
      final other = await post('binh', ['an']);
      await mine.react('an', other.id, ReactionKind.fire);
      await theirs.react('binh', photo.id, ReactionKind.fire);
      final milestone = Milestone(
        id: 'm1',
        title: 'M',
        due: now,
        createdAt: DateTime(2026, 11),
        achievedAt: DateTime(2026, 11, 30),
      );
      await mine.showMilestone('an', milestone);
      await mine.askToConfirm('an', 'binh', milestone);
      await mine.report('an', target: 'binh', photoId: other.id, reason: ReportReason.other);
      await theirs.report('binh', target: 'an', reason: ReportReason.other);

      await mine.eraseAll('an');

      expect(db.consent.keys, ['binh']);
      expect(db.profiles.keys, ['binh']);
      expect(db.usernames.values, ['binh']);
      expect(db.codes.values, ['binh']);
      expect(db.photos.keys, [other.id]);
      expect(db.reactions[other.id] ?? const {}, isEmpty);
      expect(db.milestones['an'] ?? const {}, isEmpty);
      expect(db.requests, isEmpty);
      expect(db.friendships, isEmpty);
      expect([for (final report in db.reports.values) report.reporter], ['binh']);
    },
  );

  test('the owner tidies requests to people who are no longer friends, and only those', () async {
    await befriend();
    await join('carl');
    expect(await serviceFor('an').add('an', '@carl.hoc'), AddResult.sent);
    final carl = serviceFor('carl');
    expect(await carl.accept('carl', (await carl.overview('carl')).incoming.single), isTrue);
    Milestone made(String id) => Milestone(
      id: id,
      title: id,
      due: now,
      createdAt: DateTime(2026, 11),
      achievedAt: DateTime(2026, 11, 30),
    );
    final mine = serviceFor('an');
    await mine.askToConfirm('an', 'binh', made('m1'));
    await mine.askToConfirm('an', 'carl', made('m2'));
    expect(db.requests, hasLength(2));

    // Binh deletes the account after the friendship ended: Carl stays a friend.
    db.friendships.remove(FriendsRules.pairId('an', 'binh'));
    await serviceFor('binh').eraseAll('binh');
    expect(db.requests.values.map((request) => request.friend), containsAll(['binh', 'carl']));

    await mine.tidyRequests('an');

    expect(db.requests.values.map((request) => request.friend), ['carl']);
  });

  test('tidying with no requests, or with every friend still there, deletes nothing', () async {
    await befriend();
    final mine = serviceFor('an');
    await mine.tidyRequests('an');
    await mine.askToConfirm(
      'an',
      'binh',
      Milestone(
        id: 'm1',
        title: 'M',
        due: now,
        createdAt: DateTime(2026, 11),
        achievedAt: DateTime(2026, 11, 30),
      ),
    );

    await mine.tidyRequests('an');

    expect(db.requests, hasLength(1));
  });

  test('erasing offline throws, so the account is not deleted', () async {
    await join('an');
    db.offline = true;

    await expectLater(serviceFor('an').eraseAll('an'), throwsA(isA<RemoteUnavailable>()));
  });

  test('erasing an account that never joined does nothing', () async {
    await serviceFor('an').eraseAll('an');

    expect(db.consent, isEmpty);
  });
}
