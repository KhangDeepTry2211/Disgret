// 6.4 Study groups on the web (spec 038 T110 to T116) with fakes: no Firebase, no network.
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

  testWidgets('claim: grades, a covered photo, pending, then withdrawn', (tester) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    await tapButton(tester, WebGroups.claim);
    expect(find.text(WebGroups.visualMatch), findsWidgets);
    await type(tester, WebGroups.subject, 'Giải tích');
    await type(tester, WebGroups.credits, '4');
    await type(tester, WebGroups.grade, '9,5');
    expect(find.text(WebGroups.unverified('9,5')), findsOneWidget);
    expect(enabled(tester, WebGroups.send), isFalse);
    await tapButton(tester, WebGroups.choosePhoto);
    // A photo alone is not enough: something has to be covered, and said so.
    expect(enabled(tester, WebGroups.send), isFalse);
    await tapLabel(tester, WebGroups.confirmCovered);
    expect(enabled(tester, WebGroups.send), isFalse);
    await tapButton(tester, WebGroups.addCover);
    await tapLabel(tester, WebGroups.confirmCovered);
    await tapButton(tester, WebGroups.send);

    final claim = db.claims['g1']!['uid1_a1']!;
    expect(claim.status, ClaimStatus.pending);
    final sent = img.decodeJpg(db.proofs['g1/uid1_a1']!)!;
    // The box was painted into the pixels that were sent.
    final inside = sent.getPixel((sent.width * .2).round(), (sent.height * .095).round());
    final outside = sent.getPixel((sent.width * .8).round(), (sent.height * .8).round());
    expect(inside.r, lessThan(20));
    expect(outside.r, greaterThan(220));
    expect(find.text(WebGroups.pending), findsOneWidget);

    await tapButton(tester, WebGroups.withdraw);
    await tapButton(tester, WebGroups.withdraw);
    expect(db.claims['g1']!['uid1_a1']!.status, ClaimStatus.withdrawn);
    expect(db.proofs, isEmpty);
    expect(find.text(WebGroups.claim), findsOneWidget);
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

  testWidgets('profile: wear an earned item, and settings stay one press away', (tester) async {
    await world();
    db.titles['uid1'] = {
      'g1_a1': EarnedTitle(
        groupId: 'g1',
        groupName: 'HCMUS K25',
        achievementId: 'a1',
        title: 'Qua môn sạch',
        itemId: 'cap',
        awardedAt: _now,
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
        awardedAt: _now,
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

  testWidgets('keyboard: from the achievement to the claim, cover and move a box', (tester) async {
    await world();
    await open(tester, WebRoutes.group('g1'));
    await tabTo(tester, '${WebGroups.claim}: Qua môn sạch');
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tabTo(tester, WebGroups.choosePhoto);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tabTo(tester, WebGroups.addCover);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(focusedLabel(), WebGroups.coverName(1));
    final box = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == WebGroups.coverName(1),
    );
    final before = tester.getRect(box);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(tester.getRect(box).left, greaterThan(before.left));
    expect(tester.getRect(box).top, greaterThan(before.top));
    await press(tester, LogicalKeyboardKey.delete);
    expect(box, findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
  });
}
