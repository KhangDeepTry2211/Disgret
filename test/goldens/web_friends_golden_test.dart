// 6.4 Reference pictures of the web's moments page (spec 038 T086), with a drawn sample photo.
// Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/web_friend_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/friends/web_moment_viewer.dart';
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
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import '../web/web_test_helpers.dart';

final DateTime _now = DateTime(2026, 12, 7, 15);

/// A desk drawn with rectangles: a wall, a table and a screen.
Uint8List _desk(int r, int g, int b) {
  final picture = img.Image(width: 480, height: 480);
  img.fill(picture, color: img.ColorRgb8(r, g, b));
  img.fillRect(picture, x1: 0, y1: 320, x2: 479, y2: 479, color: img.ColorRgb8(150, 100, 60));
  img.fillRect(picture, x1: 150, y1: 190, x2: 330, y2: 310, color: img.ColorRgb8(44, 62, 120));
  img.fillRect(picture, x1: 162, y1: 202, x2: 318, y2: 298, color: img.ColorRgb8(160, 210, 255));
  return img.encodeJpg(picture);
}

/// The file window "chooses" the drawn desk.
class _Desk extends DartPictures {
  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async =>
      PictureResult.ready(_desk(250, 215, 170));
}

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

  Future<ProviderContainer> open(
    WidgetTester tester,
    Brightness brightness, {
    Size size = const Size(1440, 1100),
    bool signedIn = true,
  }) async {
    final auth = FakeAuthService();
    final db = FakeFriendsBackend(clock: () => _now);
    if (signedIn) {
      final user = await auth.signUp('an@example.com', 'matkhau123');
      await AccountRepository().setOwner(user.uid, user.email);
      db.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'AAAA2222');
      for (final (uid, name) in [('uid2', 'Minh'), ('uid3', 'Vy'), ('uid4', 'Khoa')]) {
        db.addStudent(
          uid,
          name: name,
          username: '${name.toLowerCase()}.hoc',
          code: 'BBBB222${uid.substring(3)}',
        );
      }
      db.makeFriends('uid1', 'uid2');
      db.makeFriends('uid1', 'uid3');
      db.friendships['uid1_uid4'] = Friendship(a: 'uid4', b: 'uid1', from: 'uid4', createdAt: _now);
      void moment(String id, String owner, String to, Duration age, Uint8List image, String text) {
        final created = _now.subtract(age);
        db.photos[id] = FriendPhoto(
          id: id,
          owner: owner,
          to: [to],
          label: const PhotoLabel.session(25),
          caption: text,
          createdAt: created,
          expiresAt: created.add(const Duration(hours: 24)),
        );
        db.images[id] = image;
      }

      moment(
        'a',
        'uid2',
        'uid1',
        const Duration(minutes: 2),
        _desk(240, 200, 150),
        'Đề cương xong một nửa rồi',
      );
      moment('b', 'uid3', 'uid1', const Duration(minutes: 18), _desk(180, 220, 200), '');
      moment('c', 'uid1', 'uid2', const Duration(hours: 1), _desk(200, 200, 235), '');
      await SessionRepository().save(
        Session(
          id: 's1',
          habitId: 'h1',
          start: _now.subtract(const Duration(minutes: 40)),
          end: _now.subtract(const Duration(minutes: 10)),
          plannedMinutes: 30,
          focusedSeconds: 25 * 60,
          distractionCount: 0,
        ),
      );
    }
    await pumpWeb(
      tester,
      size: size,
      platformBrightness: brightness,
      overrides: [
        ...accountOverrides(auth, InMemoryRemoteStore(), friends: db),
        clockProvider.overrideWithValue(() => _now),
        tabPresenceProvider.overrideWithValue(FakeTab()),
        webPicturesProvider.overrideWithValue(_Desk()),
      ],
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
    container.read(webRouterProvider).go(WebRoutes.friends);
    await settle(tester);
    return container;
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await expectLater(find.byType(DisGretWebApp), matchesGoldenFile('web_$name.png'));
  }

  for (final brightness in Brightness.values) {
    final theme = brightness.name;
    testWidgets('moments, $theme', (tester) async {
      await open(tester, brightness);
      await shoot(tester, 'moments_$theme');
    });

    testWidgets('moments narrow, $theme', (tester) async {
      await open(tester, brightness, size: const Size(800, 1400));
      await shoot(tester, 'moments_narrow_$theme');
    });

    testWidgets('closing card, $theme', (tester) async {
      final container = await open(tester, brightness);
      container.read(webMomentIndexProvider.notifier).open(2);
      await shoot(tester, 'moments_end_$theme');
    });

    testWidgets('capture, $theme', (tester) async {
      await open(tester, brightness);
      await tester.tap(find.widgetWithText(WebButton, WebMoments.take));
      await settle(tester);
      await tester.tap(find.widgetWithText(WebButton, WebMoments.pickFile));
      await shoot(tester, 'capture_$theme');
    });

    testWidgets('moments signed out, $theme', (tester) async {
      await open(tester, brightness, signedIn: false);
      await shoot(tester, 'moments_signed_out_$theme');
    });
  }
}
