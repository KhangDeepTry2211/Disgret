// 6.4 Study groups on the web (spec 038 T110 to T116) with fakes: no Firebase, no network.
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/l10n/web_friend_strings.dart';
import 'package:focus_app/l10n/web_group_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/friends/web_pictures.dart';
import 'package:focus_app/web/friends/web_pictures_stub.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:focus_app/web/widgets/web_pressable.dart';
import 'package:hive/hive.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/fake_groups_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import 'web_test_helpers.dart';

final _now = DateTime(2026, 12, 7, 15);
final Uint8List _sheet = img.encodeJpg(
  img.fill(img.Image(width: 320, height: 240), color: img.ColorRgb8(240, 240, 240)),
);

class _Pictures extends DartPictures {
  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) =>
      prepare(_sheet, limits, onStage: onStage);
}

final _achievement = Achievement(
  id: 'a1',
  title: 'Qua môn sạch',
  type: AchievementType.allPass,
  threshold: 0,
  grade: 0,
  itemId: 'cap',
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  late FakeAuthService auth;
  late FakeFriendsBackend friends;
  late FakeGroupsBackend db;

  setUp(() async {
    await openMemoryBoxes();
    auth = FakeAuthService();
    friends = FakeFriendsBackend(clock: () => _now);
    db = FakeGroupsBackend(clock: () => _now);
  });
  tearDown(() async => Hive.close());

  /// `uid1` (An) is signed in; Bình (uid2) and Chi (uid3) are in the group with them.
  Future<void> world({List<String> admins = const ['uid2', 'uid3'], bool group = true}) async {
    final user = await auth.signUp('an@example.com', 'matkhau123');
    await AccountRepository().setOwner(user.uid, user.email);
    friends.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'AAAA2222');
    friends.addStudent('uid2', name: 'Bình', username: 'binh.hoc', code: 'BBBB2222');
    friends.addStudent('uid3', name: 'Chi', username: 'chi.hoc', code: 'CCCC2222');
    if (group) {
      db.addGroup(
        'g1',
        name: 'HCMUS K25',
        people: {'uid1': 'An', 'uid2': 'Bình', 'uid3': 'Chi'},
        admins: admins,
        set: [_achievement],
      );
    }
  }

  Claim waiting(String uid, String name) => Claim(
    claimantUid: uid,
    claimantName: name,
    achievementId: 'a1',
    entries: const [GradeEntry(subject: 'Giải tích', credits: 4, grade: 9.5)],
    computedAvg: 9.5,
    createdAt: _now,
  );

  Future<ProviderContainer> open(WidgetTester tester, String route) async {
    await pumpWeb(
      tester,
      size: const Size(1440, 1800),
      overrides: [
        ...accountOverrides(auth, InMemoryRemoteStore(), friends: friends, groups: db),
        clockProvider.overrideWithValue(() => _now),
        tabPresenceProvider.overrideWithValue(FakeTab()),
        webPicturesProvider.overrideWithValue(_Pictures()),
      ],
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
    container.read(webRouterProvider).go(route);
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(WebButton, label).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    final target = find
        .byWidgetPredicate((w) => w is WebPressable && w.semanticLabel == label)
        .first;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextField, label).first, text);
    await tester.pump();
  }

  bool enabled(WidgetTester tester, String label) =>
      tester.widget<WebButton>(find.widgetWithText(WebButton, label).last).onPressed != null;

  testWidgets('signed out: an offer to sign in, nothing about any group', (tester) async {
    await open(tester, WebRoutes.groups);
    expect(find.text(WebGroups.needsAccount), findsOneWidget);
    expect(find.text(WebGroups.create), findsNothing);
  });

  testWidgets('create a group: the founder is the only admin', (tester) async {
    await world(group: false);
    await open(tester, WebRoutes.groups);
    expect(find.text(WebGroups.none), findsOneWidget);
    await tapButton(tester, WebGroups.create);
    await type(tester, WebGroups.name, 'Nhóm Giải tích');
    await tapButton(tester, WebGroups.create);
    final group = db.groups.values.single;
    expect(group.name, 'Nhóm Giải tích');
    expect(group.adminUids, ['uid1']);
    expect(group.memberCount, 1);
    expect(find.text(WebGroups.members(1)), findsWidgets);
    expect(find.text(WebGroups.needAdmins), findsOneWidget);
  });

  testWidgets('a member sees the count and achievements, with no admin tools', (tester) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    expect(find.text(WebGroups.members(3)), findsOneWidget);
    expect(find.text('Qua môn sạch'), findsOneWidget);
    expect(find.text(WebGroups.visualMatch), findsOneWidget);
    for (final label in [
      WebGroups.addAchievement,
      WebGroups.editAchievement,
      WebGroups.deleteAchievement,
      WebGroups.invite,
      WebGroups.manage,
      WebGroups.queue,
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
    // No list of people for a member: only the number.
    expect(find.text('Bình'), findsNothing);
  });

  testWidgets('with one admin nobody can send a claim yet', (tester) async {
    await world(admins: ['uid2']);
    await open(tester, WebRoutes.group('g1'));
    expect(find.text(WebGroups.needAdmins), findsOneWidget);
    expect(enabled(tester, WebGroups.claim), isFalse);
  });

  Finder area(int n) =>
      find.byWidgetPredicate((w) => w is Semantics && w.properties.label == WebGroups.coverName(n));

  /// The claim window with grades that meet the rule and a photo chosen.
  Future<void> openClaim(WidgetTester tester) async {
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.claim);
    await type(tester, WebGroups.subject, 'Giải tích');
    await type(tester, WebGroups.credits, '4');
    await type(tester, WebGroups.grade, '9,5');
    await tapButton(tester, WebGroups.choosePhoto);
  }

  testWidgets('claim: the header starts covered, every area is confirmed, then withdrawn', (
    tester,
  ) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.claim);
    expect(find.text(WebGroups.visualMatch), findsWidgets);
    await type(tester, WebGroups.subject, 'Giải tích');
    await type(tester, WebGroups.credits, '4');
    await type(tester, WebGroups.grade, '9,5');
    expect(find.text(WebGroups.unverified('9,5')), findsOneWidget);
    expect(enabled(tester, WebGroups.checkPhoto), isFalse);
    await tapButton(tester, WebGroups.choosePhoto);
    expect(area(1), findsOneWidget);
    // With nothing covered there is nothing to look at.
    await tapButton(tester, WebGroups.removeCover);
    expect(enabled(tester, WebGroups.checkPhoto), isFalse);
    await tapButton(tester, WebGroups.addCover);
    await tapButton(tester, WebGroups.addCover);
    await tapButton(tester, WebGroups.removeCover);
    await tapButton(tester, WebGroups.removeCover);
    await tapButton(tester, WebGroups.addCover);

    await tapButton(tester, WebGroups.checkPhoto);
    expect(find.text(WebGroups.previewTitle), findsOneWidget);
    expect(enabled(tester, WebGroups.send), isFalse);
    // Going back sends nothing.
    await tapButton(tester, WebGroups.backToCover);
    expect(db.claims['g1'] ?? const {}, isEmpty);
    expect(db.proofs, isEmpty);

    await tapButton(tester, WebGroups.addCover);
    await tapButton(tester, WebGroups.checkPhoto);
    await tapLabel(tester, WebGroups.confirmArea(1));
    await tapLabel(tester, WebGroups.confirmCovered);
    expect(enabled(tester, WebGroups.send), isFalse, reason: 'area 2 is not confirmed');
    await tapLabel(tester, WebGroups.confirmArea(2));
    final shown = tester
        .widgetList<Image>(find.byType(Image))
        .where((i) => i.semanticLabel == WebGroups.previewTitle)
        .single;
    await tapButton(tester, WebGroups.send);

    final claim = db.claims['g1']!['uid1_a1']!;
    expect(claim.status, ClaimStatus.pending);
    // What was shown is what was sent.
    expect(db.proofs['g1/uid1_a1'], (shown.image as MemoryImage).bytes);
    final sent = img.decodeJpg(db.proofs['g1/uid1_a1']!)!;
    num red(double x, double y) =>
        sent.getPixel((sent.width * x).round(), (sent.height * y).round()).r;
    // The areas were painted into the pixels, the rest left alone.
    expect(red(.9, .1), lessThan(20), reason: 'the whole header width');
    expect(red(.3, .27), lessThan(20), reason: 'the added area');
    expect(red(.8, .8), greaterThan(220));
    expect(find.text(WebGroups.pending), findsOneWidget);

    await tapButton(tester, WebGroups.withdraw);
    await tapButton(tester, WebGroups.withdraw);
    expect(db.claims['g1']!['uid1_a1']!.status, ClaimStatus.withdrawn);
    expect(db.proofs, isEmpty);
    expect(find.text(WebGroups.claim), findsOneWidget);
  });

  testWidgets('cover areas by mouse: drag to add one, drag it, drag its corner', (tester) async {
    await world();
    await openClaim(tester);
    await tester.ensureVisible(area(1));
    await tester.pumpAndSettle();
    final photo = tester.getRect(
      find.byWidgetPredicate((w) => w is Image && w.semanticLabel == WebGroups.step2),
    );
    Offset at(double x, double y) => photo.topLeft + Offset(photo.width * x, photo.height * y);
    Future<void> drag(Offset from, Offset to) async {
      final mouse = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
      await mouse.moveTo(Offset.lerp(from, to, .5)!);
      await tester.pump();
      await mouse.moveTo(to);
      await tester.pump();
      await mouse.up();
      await tester.pumpAndSettle();
    }

    void near(Rect box, double left, double top, double right, double bottom) {
      expect(box.left, moreOrLessEquals(at(left, top).dx, epsilon: 2));
      expect(box.top, moreOrLessEquals(at(left, top).dy, epsilon: 2));
      expect(box.right, moreOrLessEquals(at(right, bottom).dx, epsilon: 2));
      expect(box.bottom, moreOrLessEquals(at(right, bottom).dy, epsilon: 2));
    }

    await drag(at(.2, .4), at(.5, .6));
    near(tester.getRect(area(2)), .2, .4, .5, .6);
    await drag(at(.35, .5), at(.45, .6));
    near(tester.getRect(area(2)), .3, .5, .6, .7);
    expect(area(3), findsNothing, reason: 'moving an area does not draw another');
    await drag(tester.getCenter(find.byKey(const ValueKey('cover-handle-1'))), at(.8, .9));
    near(tester.getRect(area(2)), .3, .5, .8, .9);
    // Past the edge it stops at the edge.
    await drag(at(.8, .9), at(1.3, 1.3));
    near(tester.getRect(area(2)), .3, .5, 1, 1);
    expect(area(3), findsNothing);
  });

  testWidgets('cover areas by keyboard: add, move, resize, remove', (tester) async {
    await world();
    await openClaim(tester);
    await tabTo(tester, WebGroups.addCover);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(focusedLabel(), WebGroups.coverName(2));
    final before = tester.getRect(area(2));
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowDown);
    final moved = tester.getRect(area(2));
    expect(moved.left, greaterThan(before.left));
    expect(moved.top, greaterThan(before.top));
    expect(moved.size.width, moreOrLessEquals(before.width, epsilon: .5));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    final grown = tester.getRect(area(2));
    expect(grown.width, greaterThan(moved.width));
    expect(grown.height, greaterThan(moved.height));
    expect(grown.left, moreOrLessEquals(moved.left, epsilon: .5));
    await press(tester, LogicalKeyboardKey.delete);
    expect(area(2), findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
  });

  testWidgets('too much showing: the photo goes at once and the claimant is told', (tester) async {
    await world(admins: ['uid1', 'uid2']);
    db.addClaim('g1', waiting('uid3', 'Chi'), _sheet);
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.review);
    await tapLabel(tester, WebGroups.reasons['uncovered']!);
    await tapButton(tester, WebGroups.reject);
    expect(db.claims['g1']!['uid3_a1']!.rejectReason, RejectReason.uncovered);
    expect(db.proofs, isEmpty);
  });

  testWidgets('a claimant refused for showing too much is asked to cover more', (tester) async {
    await world();
    db.addClaim(
      'g1',
      waiting('uid1', 'An').decided(ClaimStatus.rejected, _now, RejectReason.uncovered),
    );
    await open(tester, WebRoutes.group('g1'));
    expect(find.text(WebGroups.rejected(WebGroups.reasons['uncovered']!)), findsOneWidget);
    expect(find.text(WebGroups.coverMore), findsOneWidget);
    await tapButton(tester, WebGroups.resend);
    expect(find.text(WebGroups.coverMore), findsNWidgets(2));
  });

  testWidgets('review: approving needs the tick; the photo goes, the title appears', (
    tester,
  ) async {
    await world(admins: ['uid1', 'uid2']);
    db.addClaim('g1', waiting('uid3', 'Chi'), _sheet);
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.review);
    expect(find.text(WebGroups.visualMatch), findsWidgets);
    expect(enabled(tester, WebGroups.approve), isFalse);
    expect(enabled(tester, WebGroups.reject), isFalse);
    await tapLabel(tester, WebGroups.matches);
    await tapButton(tester, WebGroups.approve);
    expect(db.claims['g1']!['uid3_a1']!.status, ClaimStatus.approved);
    expect(db.proofs, isEmpty);
    expect(db.titles['uid3']!.values.single.itemId, 'cap');
    expect(db.cards.values.single.owner, 'uid3');
    expect(find.text(WebGroups.recentLine('Chi', 'Qua môn sạch')), findsOneWidget);
    expect(find.text(WebGroups.queueNone), findsOneWidget);
  });

  testWidgets('review: rejecting needs a reason, which the claimant reads', (tester) async {
    await world(admins: ['uid1', 'uid2']);
    db.addClaim('g1', waiting('uid3', 'Chi'), _sheet);
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.review);
    await tapLabel(tester, WebGroups.reasons['unclear']!);
    await tapButton(tester, WebGroups.reject);
    expect(db.claims['g1']!['uid3_a1']!.rejectReason, RejectReason.unclear);
    expect(db.proofs, isEmpty);
    expect(db.titles, isEmpty);
  });

  testWidgets('an admin does not find their own claim in the queue', (tester) async {
    await world(admins: ['uid1', 'uid2']);
    db.addClaim('g1', waiting('uid1', 'An'), _sheet);
    await open(tester, WebRoutes.group('g1'));
    expect(find.text(WebGroups.queueNone), findsOneWidget);
    expect(find.text(WebGroups.review), findsNothing);
    expect(find.text(WebGroups.pending), findsOneWidget);
  });

  testWidgets('the only admin is told to name another before leaving', (tester) async {
    await world(admins: ['uid1']);
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.leave);
    await tapButton(tester, WebGroups.leave);
    expect(find.text(WebGroups.needAnotherAdmin), findsOneWidget);
    expect(db.groups['g1']!.memberCount, 3);

    await tapButton(tester, WebGroups.manage);
    await tapButton(tester, WebGroups.makeAdmin);
    expect(db.groups['g1']!.adminUids, hasLength(2));
    await tapButton(tester, WebMoments.close);
    // The message stays with its page.
    final router = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)))
        .read(webRouterProvider);
    router.go(WebRoutes.friends);
    await tester.pumpAndSettle();
    expect(find.text(WebGroups.needAnotherAdmin), findsNothing);
  });

  testWidgets('members, narrow window: the button goes under the name', (tester) async {
    await world(admins: ['uid1']);
    await open(tester, WebRoutes.group('g1'));
    tester.view.physicalSize = const Size(420, 900);
    await tester.pumpAndSettle();
    await tapButton(tester, WebGroups.manage);

    final name = find.text('Chi').last;
    final change = find.widgetWithText(WebButton, WebGroups.makeAdmin).last;
    expect(tester.getTopLeft(change).dy, greaterThanOrEqualTo(tester.getBottomLeft(name).dy));
  });

  testWidgets('claim, narrow window: the subject has a line of its own', (tester) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    tester.view.physicalSize = const Size(420, 900);
    await tester.pumpAndSettle();
    await tapButton(tester, WebGroups.claim);

    final subject = find.widgetWithText(TextField, WebGroups.subject);
    expect(tester.getSize(subject).width, greaterThan(250));
    expect(
      tester.getTopLeft(find.widgetWithText(TextField, WebGroups.credits)).dy,
      greaterThan(tester.getBottomLeft(subject).dy - 1),
    );
  });

  testWidgets('profile: wear an earned item, and settings stay one press away', (tester) async {
    await world();
    db.titles['uid1'] = {
      'g1_a1': EarnedTitle(
        groupId: 'g1',
        groupName: 'HCMUS K25',
        achievementId: 'a1',
        title: 'Qua môn sạch',
        itemId: 'cap',
      ),
    };
    final container = await open(tester, WebRoutes.profile);
    expect(find.text('@an.hoc'), findsOneWidget);
    expect(find.text(WebGroups.notWearing), findsOneWidget);
    await tapButton(tester, WebGroups.wear(WebGroups.items['cap']!));
    expect(db.titles['uid1']!['g1_a1']!.worn, isTrue);
    expect(find.text(WebGroups.wearing), findsOneWidget);
    await tapButton(tester, WebGroups.settings);
    expect(
      container.read(webRouterProvider).routerDelegate.currentConfiguration.uri.path,
      WebRoutes.settings,
    );
  });

  testWidgets('profile: my own page counts the groups and says friends see them', (tester) async {
    await world();
    await open(tester, WebRoutes.profile);
    expect(find.text(WebGroups.friendsSee), findsOneWidget);
    expect(find.text(WebGroups.neverGrades), findsOneWidget);
    expect(find.text('HCMUS K25'), findsOneWidget);
    expect(find.text(WebGroups.memberSince(12)), findsOneWidget);
    for (final label in [
      WebGroups.statStreak,
      WebGroups.statMinutes,
      WebGroups.statGroups,
      WebGroups.todayPhotos,
      WebGroups.noPhotos,
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  void earnedByBinh() => db.titles['uid2'] = {
    'g1_a1': EarnedTitle(
      groupId: 'g1',
      groupName: 'HCMUS K25',
      achievementId: 'a1',
      title: 'Qua môn sạch',
      itemId: 'cap',
      worn: true,
    ),
  };

  testWidgets('a friend\'s page: groups, titles and items; no numbers, nothing to wear', (
    tester,
  ) async {
    await world();
    friends.makeFriends('uid1', 'uid2');
    earnedByBinh();
    db.addClaim('g1', waiting('uid2', 'Bình'), _sheet);
    await open(tester, WebRoutes.person('uid2'));
    expect(find.text(WebGroups.profileOf('Bình')), findsOneWidget);
    expect(find.text('@binh.hoc'), findsOneWidget);
    expect(find.text('HCMUS K25'), findsOneWidget);
    expect(find.text('Qua môn sạch'), findsOneWidget);
    expect(find.text(WebGroups.itemLine(WebGroups.items['cap']!)), findsOneWidget);
    expect(find.text(WebGroups.wearing), findsOneWidget);
    for (final label in [
      WebGroups.takeOff(WebGroups.items['cap']!),
      WebGroups.statStreak,
      WebGroups.statMinutes,
      WebGroups.memberSince(12),
      'Giải tích',
      '9,5',
      WebGroups.pending,
    ]) {
      expect(find.textContaining(label), findsNothing, reason: label);
    }
  });

  testWidgets('somebody who is not a friend has no page to read', (tester) async {
    await world();
    earnedByBinh();
    await open(tester, WebRoutes.person('uid2'));
    expect(find.text(WebGroups.notFriend), findsOneWidget);
    expect(find.text('HCMUS K25'), findsNothing);
    expect(find.text('Qua môn sạch'), findsNothing);
  });

  testWidgets('a friend\'s page opens from their menu in the people list', (tester) async {
    await world();
    friends.makeFriends('uid1', 'uid2');
    final container = await open(tester, WebRoutes.friends);
    await tapLabel(tester, WebMoments.options('Bình'));
    await tapButton(tester, WebGroups.viewProfile);
    expect(
      container.read(webRouterProvider).routerDelegate.currentConfiguration.uri.path,
      WebRoutes.person('uid2'),
    );
  });

  testWidgets('a friend\'s new title is a card in the moments, without reactions', (tester) async {
    await world();
    friends.makeFriends('uid1', 'uid2');
    final card = AwardCard(
      owner: 'uid2',
      ownerName: 'Bình',
      groupId: 'g1',
      groupName: 'HCMUS K25',
      achievementId: 'a1',
      title: 'Qua môn sạch',
      itemId: 'cap',
      createdAt: _now.subtract(const Duration(minutes: 5)),
      expiresAt: _now.add(const Duration(hours: 23)),
    );
    db.cards[card.id] = card;
    await open(tester, WebRoutes.friends);
    expect(find.text(WebGroups.awardOf('Bình')), findsOneWidget);
    expect(find.text(AppStrings.reactionPrivate('Bình')), findsNothing);
    await tapLabel(tester, WebMoments.next);
    expect(find.text(WebGroups.endCount(1, more: false)), findsOneWidget);
  });

  testWidgets('a narrow window holds every group page without overflowing', (tester) async {
    await world(admins: ['uid1', 'uid2']);
    db.addClaim('g1', waiting('uid3', 'Chi'), _sheet);
    db.titles['uid1'] = {
      'g1_a1': EarnedTitle(
        groupId: 'g1',
        groupName: 'HCMUS K25',
        achievementId: 'a1',
        title: 'Qua môn sạch',
        itemId: 'cap',
        worn: true,
      ),
    };
    final container = await open(tester, WebRoutes.group('g1'));
    tester.view.physicalSize = const Size(390, 2400);
    for (final route in [
      WebRoutes.group('g1'),
      WebRoutes.groups,
      WebRoutes.groupNew,
      WebRoutes.profile,
      WebRoutes.person('uid2'),
    ]) {
      container.read(webRouterProvider).go(route);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: route);
    }
    container.read(webRouterProvider).go(WebRoutes.group('g1'));
    await tester.pumpAndSettle();
    await tapButton(tester, WebGroups.review);
    expect(tester.takeException(), isNull, reason: 'review');
    await tapButton(tester, WebMoments.close);
    await tapButton(tester, WebGroups.claim);
    expect(tester.takeException(), isNull, reason: 'claim');
  });

  testWidgets('keyboard: from the achievement to the claim and its photo', (tester) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    await tabTo(tester, '${WebGroups.claim}: Qua môn sạch');
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tabTo(tester, WebGroups.choosePhoto);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tabTo(tester, WebGroups.coverName(1));
    await press(tester, LogicalKeyboardKey.escape);
  });
}
