// 6.4 Reference pictures of the web's study groups (spec 038 T116), with drawn sample data.
// Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/l10n/web_group_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/friends/web_pictures.dart';
import 'package:focus_app/web/friends/web_pictures_stub.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/fake_groups_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import '../web/web_test_helpers.dart';

final DateTime _now = DateTime(2026, 12, 7, 15);

/// A grade sheet drawn with rectangles: a heading and rows of marks.
Uint8List _sheet() {
  final picture = img.Image(width: 480, height: 360);
  img.fill(picture, color: img.ColorRgb8(250, 248, 240));
  final ink = img.ColorRgb8(90, 90, 100);
  img.fillRect(picture, x1: 30, y1: 24, x2: 250, y2: 44, color: ink);
  for (var row = 0; row < 7; row++) {
    final y = 90 + row * 36;
    img.fillRect(picture, x1: 30, y1: y, x2: 230 + (row % 3) * 20, y2: y + 10, color: ink);
    img.fillRect(picture, x1: 400, y1: y, x2: 440, y2: y + 10, color: ink);
  }
  return img.encodeJpg(picture);
}

class _Pictures extends DartPictures {
  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async =>
      PictureResult.ready(_sheet());
}

Achievement _achievement(
  String id,
  String title,
  AchievementType type,
  String item, {
  double threshold = 0,
  double grade = 0,
}) => Achievement(
  id: id,
  title: title,
  type: type,
  threshold: threshold,
  grade: grade,
  itemId: item,
  createdAt: DateTime(2026, 12, 1),
);

Claim _claim(String uid, String name, String achievement, ClaimStatus status) => Claim(
  claimantUid: uid,
  claimantName: name,
  achievementId: achievement,
  entries: const [
    GradeEntry(subject: 'Giải tích', credits: 4, grade: 9.5),
    GradeEntry(subject: 'Cấu trúc dữ liệu', credits: 4, grade: 10),
    GradeEntry(subject: 'Tiếng Anh', credits: 3, grade: 9),
  ],
  computedAvg: 9.55,
  status: status,
  createdAt: _now.subtract(const Duration(days: 1)),
  decidedAt: status == ClaimStatus.pending ? null : _now,
);

void main() {
  setUpAll(() async {
    Future<void> load(String family, List<String> assets) async {
      final loader = FontLoader(family);
      for (final asset in assets) {
        loader.addFont(rootBundle.load('assets/fonts/$asset'));
      }
      await loader.load();
    }

    await load('Bricolage Grotesque', ['BricolageGrotesque-Variable.ttf']);
    await load('Be Vietnam Pro', [
      'BeVietnamPro-Regular.ttf',
      'BeVietnamPro-Medium.ttf',
      'BeVietnamPro-SemiBold.ttf',
      'BeVietnamPro-Bold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    // Pictures decode outside the test clock.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// An (uid1) is an admin of the first group, with Bình.
  Future<void> open(
    WidgetTester tester,
    Brightness brightness,
    String route, {
    Size size = const Size(1440, 1200),
  }) async {
    final auth = FakeAuthService();
    final friends = FakeFriendsBackend(clock: () => _now);
    final db = FakeGroupsBackend(clock: () => _now);
    final user = await auth.signUp('an@example.com', 'matkhau123');
    await AccountRepository().setOwner(user.uid, user.email);
    friends.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'AAAA2222');
    friends.addStudent('uid2', name: 'Bình', username: 'binh.hoc', code: 'BBBB2222');
    friends.makeFriends('uid1', 'uid2');
    db.addGroup(
      'g1',
      name: 'HCMUS K25',
      people: {'uid1': 'An', 'uid2': 'Bình', 'uid3': 'Chi', 'uid4': 'Dũng'},
      admins: ['uid1', 'uid2'],
      set: [
        _achievement(
          'a1',
          'Thủ khoa ba môn',
          AchievementType.countGte,
          'bow',
          threshold: 3,
          grade: 10,
        ),
        _achievement('a2', 'Trung bình từ 9', AchievementType.avgGte, 'glasses', threshold: 9),
        _achievement('a3', 'Qua môn sạch', AchievementType.allPass, 'cap'),
      ],
    );
    db.addGroup(
      'g2',
      name: 'CLB Giải tích',
      people: {'uid1': 'An', 'uid5': 'Hà'},
      admins: ['uid5'],
      color: GroupColor.green,
    );
    db.addClaim('g1', _claim('uid1', 'An', 'a2', ClaimStatus.pending));
    db.addClaim('g1', _claim('uid1', 'An', 'a3', ClaimStatus.approved));
    db.addClaim('g1', _claim('uid3', 'Chi', 'a2', ClaimStatus.pending), _sheet());
    db.awards['g1'] = {
      'uid4_a1': GroupAward(
        uid: 'uid4',
        name: 'Dũng',
        achievementId: 'a1',
        title: 'Thủ khoa ba môn',
        itemId: 'bow',
        awardedAt: _now,
      ),
    };
    db.titles['uid1'] = {
      'g1_a3': EarnedTitle(
        groupId: 'g1',
        groupName: 'HCMUS K25',
        achievementId: 'a3',
        title: 'Qua môn sạch',
        itemId: 'cap',
        awardedAt: _now,
        worn: true,
      ),
    };
    db.titles['uid2'] = {
      'g1_a1': EarnedTitle(
        groupId: 'g1',
        groupName: 'HCMUS K25',
        achievementId: 'a1',
        title: 'Thủ khoa ba môn',
        itemId: 'bow',
        awardedAt: _now,
        worn: true,
      ),
    };
    final card = AwardCard(
      owner: 'uid2',
      ownerName: 'Bình',
      groupId: 'g1',
      groupName: 'HCMUS K25',
      achievementId: 'a1',
      title: 'Thủ khoa ba môn',
      itemId: 'bow',
      createdAt: _now.subtract(const Duration(minutes: 5)),
      expiresAt: _now.add(const Duration(hours: 23)),
    );
    db.cards[card.id] = card;
    await pumpWeb(
      tester,
      size: size,
      platformBrightness: brightness,
      overrides: [
        ...accountOverrides(auth, InMemoryRemoteStore(), friends: friends, groups: db),
        clockProvider.overrideWithValue(() => _now),
        tabPresenceProvider.overrideWithValue(FakeTab()),
        webPicturesProvider.overrideWithValue(_Pictures()),
      ],
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
    container.read(webRouterProvider).go(route);
    await settle(tester);
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await expectLater(find.byType(DisGretWebApp), matchesGoldenFile('web_$name.png'));
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.widgetWithText(WebButton, label).first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle(tester);
  }

  for (final brightness in Brightness.values) {
    final theme = brightness.name;
    for (final (name, route) in [
      ('groups', WebRoutes.groups),
      ('group_new', WebRoutes.groupNew),
      ('group', WebRoutes.group('g1')),
      ('profile', WebRoutes.profile),
      ('friend_profile', WebRoutes.person('uid2')),
      ('award_card', WebRoutes.friends),
    ]) {
      testWidgets('$name, $theme', (tester) async {
        await open(tester, brightness, route);
        await shoot(tester, '${name}_$theme');
      });
    }

    testWidgets('group narrow, $theme', (tester) async {
      await open(tester, brightness, WebRoutes.group('g1'), size: const Size(800, 1900));
      await shoot(tester, 'group_narrow_$theme');
    });

    testWidgets('claim, $theme', (tester) async {
      await open(tester, brightness, WebRoutes.group('g1'));
      await tap(tester, WebGroups.claim);
      await tester.enterText(find.widgetWithText(TextField, WebGroups.subject), 'Giải tích');
      await tester.enterText(find.widgetWithText(TextField, WebGroups.credits), '4');
      await tester.enterText(find.widgetWithText(TextField, WebGroups.grade), '10');
      await tap(tester, WebGroups.choosePhoto);
      await tap(tester, WebGroups.addCover);
      await shoot(tester, 'claim_$theme');
      // Three subjects at 10, so the photo can be looked at before sending.
      for (var i = 1; i < 3; i++) {
        await tap(tester, WebGroups.addSubject);
        for (final (label, text) in [
          (WebGroups.subject, 'Đại số $i'),
          (WebGroups.credits, '3'),
          (WebGroups.grade, '10'),
        ]) {
          await tester.enterText(find.widgetWithText(TextField, label).at(i), text);
        }
      }
      await tester.pump();
      await tap(tester, WebGroups.checkPhoto);
      expect(find.text(WebGroups.previewTitle), findsOneWidget);
      await shoot(tester, 'proof_preview_$theme');
    });

    testWidgets('review, $theme', (tester) async {
      await open(tester, brightness, WebRoutes.group('g1'));
      await tap(tester, WebGroups.review);
      await shoot(tester, 'review_$theme');
    });
  }
}
