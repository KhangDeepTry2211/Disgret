// 6.4 Moments on the web (spec 038 T080 to T086) with fakes: no Firebase, no network, no camera.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/l10n/web_account_strings.dart';
import 'package:focus_app/l10n/web_friend_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/services/photo_prep.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/friends/web_camera.dart';
import 'package:focus_app/web/friends/web_moment_viewer.dart';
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
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import 'web_test_helpers.dart';

final _now = DateTime(2026, 12, 7, 15);
final Uint8List _jpeg = img.encodeJpg(img.Image(width: 64, height: 48));

/// The file window: gives [file] to the real encoder, or nothing when it is closed.
class FakePictures extends DartPictures {
  FakePictures(this.file);

  final Uint8List? file;

  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async {
    final chosen = file;
    return chosen == null ? null : prepare(chosen, limits, onStage: onStage);
  }
}

class FakeCamera implements WebCamera {
  FakeCamera({this.works = true, this.refusal = CameraStart.failed});

  final bool works;
  final CameraStart refusal;
  bool closed = false;

  @override
  Future<CameraStart> open() async => works ? CameraStart.ok : refusal;

  @override
  Widget preview() => const Text('camera preview');

  @override
  Future<Uint8List?> capture() async => _jpeg;

  @override
  void close() => closed = true;
}

void main() {
  late FakeAuthService auth;
  late FakeFriendsBackend db;

  setUp(() async {
    await openMemoryBoxes();
    auth = FakeAuthService();
    db = FakeFriendsBackend(clock: () => _now);
  });
  tearDown(() async => Hive.close());

  /// `uid1` is the signed-in student, `uid2` (Minh) a friend, `uid3` (Vy) a stranger.
  Future<void> world({bool joined = true, bool friend = true}) async {
    final user = await auth.signUp('an@example.com', 'matkhau123');
    await AccountRepository().setOwner(user.uid, user.email);
    if (joined) db.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'AAAA2222');
    db.addStudent('uid2', name: 'Minh', username: 'minh.hoc', code: 'BBBB2222');
    db.addStudent('uid3', name: 'Vy', username: 'vy.hoc', code: 'CCCC2222');
    if (friend) db.makeFriends('uid1', 'uid2');
  }

  FriendPhoto moment(
    String id, {
    String owner = 'uid2',
    List<String> to = const ['uid1'],
    Duration age = const Duration(minutes: 2),
    String caption = '',
  }) {
    final created = _now.subtract(age);
    final photo = FriendPhoto(
      id: id,
      owner: owner,
      to: to,
      label: const PhotoLabel.session(25),
      caption: caption,
      createdAt: created,
      expiresAt: created.add(const Duration(hours: 24)),
    );
    db.photos[id] = photo;
    db.images[id] = _jpeg;
    return photo;
  }

  Future<void> recentSession() => SessionRepository().save(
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

  Future<ProviderContainer> open(
    WidgetTester tester, {
    Size size = const Size(1440, 1600),
    FakeCamera? camera,
    Uint8List? picked,
    List<Override> overrides = const [],
  }) async {
    await pumpWeb(
      tester,
      size: size,
      overrides: [
        ...accountOverrides(auth, InMemoryRemoteStore(), friends: db),
        clockProvider.overrideWithValue(() => _now),
        tabPresenceProvider.overrideWithValue(FakeTab()),
        webCameraProvider.overrideWithValue(() => camera ?? FakeCamera()),
        webPicturesProvider.overrideWithValue(FakePictures(picked ?? _jpeg)),
        photoPrepProvider.overrideWithValue((bytes) async => PhotoPrep.prepare(bytes)),
        ...overrides,
      ],
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
    container.read(webRouterProvider).go(WebRoutes.friends);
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
    await tester.enterText(find.widgetWithText(TextField, label), text);
    await tester.pump();
  }

  testWidgets('a narrow window: arrows under the picture, a whole name and closing card', (
    tester,
  ) async {
    await world();
    const name = 'Nguyễn Hoàng Minh Châu';
    db.addStudent('uid4', name: name, username: 'chau.hoc', code: 'DDDD2222');
    db.makeFriends('uid1', 'uid4');
    moment('a', owner: 'uid4');
    final container = await open(tester, size: const Size(420, 900));

    final previous = find.byWidgetPredicate(
      (w) => w is WebPressable && w.semanticLabel == WebMoments.previous,
    );
    final words = find.text('$name · ${AppStrings.friendsAgo(const Duration(minutes: 2))}');
    expect(tester.widget<Text>(words).overflow, isNull);
    expect(tester.getTopLeft(previous).dy, greaterThan(tester.getBottomLeft(words).dy + 200));

    // The closing words may be taller than a square of this width: no overflow.
    container.read(webMomentIndexProvider.notifier).open(1);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(WebButton, WebMoments.startFocus), findsOneWidget);
  });

  group('before the feed', () {
    testWidgets('signed out: an offer to sign in, nothing else', (tester) async {
      await open(tester);
      expect(find.text(WebMoments.signInFirst), findsOneWidget);
      expect(find.text(WebMoments.take), findsNothing);
    });

    testWidgets('not joined: the consent comes first; under 13 saves nothing', (tester) async {
      await world(joined: false, friend: false);
      await open(tester);
      expect(find.text(AppStrings.consentTitle), findsOneWidget);
      await tapButton(tester, WebAccount.ageNo);
      expect(find.text(WebAccount.underProfile), findsOneWidget);
      expect(db.consent.containsKey('uid1'), isFalse);
    });

    testWidgets('joining opens the page', (tester) async {
      await world(joined: false, friend: false);
      await open(tester);
      await type(tester, AppStrings.consentShareName, 'An');
      await type(tester, AppStrings.consentUsername, 'an.moi');
      await tapButton(tester, WebAccount.profileSubmit);
      expect(find.text(AppStrings.feedNoFriends), findsOneWidget);
      expect(db.profiles['uid1']!.username, 'an.moi');
    });
  });

  group('people', () {
    testWidgets('add by handle: sent, and a wrong name says so', (tester) async {
      await world(friend: false);
      await open(tester);
      await type(tester, AppStrings.manageAddLabel, 'khong.ai');
      await tapButton(tester, AppStrings.manageSend);
      expect(find.text(AppStrings.addNotFound), findsOneWidget);
      await type(tester, AppStrings.manageAddLabel, '@vy.hoc');
      await tapButton(tester, AppStrings.manageSend);
      expect(find.text(AppStrings.addSent), findsOneWidget);
      expect(db.friendships.values.single.status, FriendStatus.pending);
      await tapButton(tester, AppStrings.cancelRequest);
      expect(db.friendships, isEmpty);
    });

    testWidgets('accept a request, then end the friendship', (tester) async {
      await world(friend: false);
      db.friendships['uid1_uid3'] = Friendship(a: 'uid3', b: 'uid1', from: 'uid3', createdAt: _now);
      await open(tester);
      await tapButton(tester, AppStrings.accept);
      expect(db.areFriends('uid1', 'uid3'), isTrue);
      await tapLabel(tester, WebMoments.options('Vy'));
      await tapButton(tester, AppStrings.removeFriend);
      await tapButton(tester, AppStrings.removeFriend);
      expect(db.friendships, isEmpty);
    });

    testWidgets('block from the menu, then unblock', (tester) async {
      await world();
      moment('p1');
      await open(tester);
      await tapLabel(tester, WebMoments.options('Minh'));
      await tapButton(tester, AppStrings.block);
      await tapButton(tester, AppStrings.block);
      expect(db.isBlocked('uid1', 'uid2'), isTrue);
      expect(db.areFriends('uid1', 'uid2'), isFalse);
      expect(find.text(AppStrings.manageBlocked), findsOneWidget);
      await tapButton(tester, AppStrings.unblock);
      expect(db.isBlocked('uid1', 'uid2'), isFalse);
      expect(find.text(AppStrings.unblockNote), findsOneWidget);
    });
  });

  group('the bounded feed', () {
    testWidgets('newest first, no message box, then the closing card', (tester) async {
      await world();
      moment('old', age: const Duration(hours: 3), caption: 'cũ hơn');
      moment('new', caption: 'mới nhất');
      moment('gone', age: const Duration(hours: 25), caption: 'hết hạn');
      await open(tester);
      expect(find.text('mới nhất'), findsOneWidget);
      expect(find.text('hết hạn'), findsNothing);
      expect(
        find.descendant(of: find.byType(WebMomentViewer), matching: find.byType(TextField)),
        findsNothing,
      );
      await tapLabel(tester, WebMoments.next);
      expect(find.text('cũ hơn'), findsOneWidget);
      await tapLabel(tester, WebMoments.next);
      expect(find.text(AppStrings.feedEnd(2, more: false)), findsOneWidget);
      expect(find.text(AppStrings.feedEndHint), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.feedEndHint), findsOneWidget, reason: 'nothing after the end');
    });

    testWidgets('at most 20, and the closing card says there were more', (tester) async {
      await world();
      for (var i = 0; i < 23; i++) {
        moment('p$i', age: Duration(minutes: i + 1));
      }
      final container = await open(tester);
      expect(container.read(friendsFeedProvider).value!.page.photos, hasLength(20));
      container.read(webMomentIndexProvider.notifier).open(20);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.feedEnd(20, more: true)), findsOneWidget);
    });

    testWidgets('a photo sent to others, or by a stranger, is not there', (tester) async {
      await world();
      moment('x', to: ['uid3'], caption: 'cho người khác');
      moment('y', owner: 'uid3', caption: 'người lạ');
      await open(tester);
      expect(find.text(AppStrings.feedEnd(0, more: false)), findsOneWidget);
    });

    testWidgets('one private reaction: choose, change, take back', (tester) async {
      await world();
      moment('p1');
      await open(tester);
      await tapLabel(tester, AppStrings.reactionCheer);
      expect(db.reactions['p1']!['uid1'], ReactionKind.cheer);
      await tapLabel(tester, AppStrings.reactionGreat);
      expect(db.reactions['p1'], {'uid1': ReactionKind.great});
      await tapLabel(tester, AppStrings.reactionGreat);
      expect(db.reactions['p1'] ?? const {}, isEmpty);
      expect(find.text(AppStrings.reactionPrivate('Minh')), findsOneWidget);
    });

    testWidgets('a report hides the photo at once', (tester) async {
      await world();
      moment('p1', caption: 'ảnh bị báo');
      await open(tester);
      await tapLabel(tester, WebMoments.options('Minh'));
      await tapButton(tester, AppStrings.report);
      await tapLabel(tester, AppStrings.reportBullying);
      await tapButton(tester, AppStrings.reportSend);
      final report = db.reports.values.single;
      expect(report.reason, ReportReason.bullying);
      expect(find.text('ảnh bị báo'), findsNothing);
      expect(find.text(AppStrings.reportDone), findsOneWidget);
    });

    testWidgets('my photo: who reacted, and deleting it', (tester) async {
      await world();
      moment('mine', owner: 'uid1', to: ['uid2']);
      db.reactions['mine'] = {'uid2': ReactionKind.fire};
      await open(tester);
      await tapLabel(tester, '${WebMoments.mine}, ${WebMoments.postedAt('14:58')}');
      expect(find.text('Minh · ${AppStrings.reactionFire}'), findsOneWidget);
      await tapButton(tester, AppStrings.momentDelete);
      await tapButton(tester, AppStrings.momentDelete);
      expect(db.photos, isEmpty);
    });

    testWidgets('my expired photo is removed online when the page opens', (tester) async {
      await world();
      moment('old-mine', owner: 'uid1', to: ['uid2'], age: const Duration(hours: 30));
      await open(tester);
      expect(db.photos, isEmpty);
      expect(find.text(WebMoments.expired), findsOneWidget, reason: 'a copy stays here');
    });

    testWidgets('offline says so and offers a retry', (tester) async {
      await world();
      db.offline = true;
      await open(tester, overrides: [friendsRetryWaitsProvider.overrideWithValue(const [])]);
      expect(find.text(AppStrings.friendsFailed), findsOneWidget);
      db.offline = false;
      await tapButton(tester, WebAccount.retry);
      expect(find.text(WebMoments.take), findsOneWidget);
    });
  });

  group('capture', () {
    testWidgets('without a finished session there is nothing to show off', (tester) async {
      await world();
      await open(tester);
      await tapButton(tester, WebMoments.take);
      expect(find.text(AppStrings.postNoLabel), findsOneWidget);
      expect(find.text(WebMoments.openCamera), findsNothing);
    });

    testWidgets('from a file: the label of the session, small JPEG, chosen friends', (
      tester,
    ) async {
      await world();
      db.makeFriends('uid1', 'uid3');
      await recentSession();
      final big = img.encodeJpg(img.Image(width: 2400, height: 1800), quality: 100);
      final container = await open(tester, picked: big);
      await tapButton(tester, WebMoments.take);
      await tapButton(tester, WebMoments.pickFile);
      expect(find.text(AppStrings.labelSession(25)), findsOneWidget);
      await tapLabel(tester, 'Vy');
      await type(tester, WebMoments.captionLabel, 'xong chương 3');
      await tapButton(tester, AppStrings.postSend);

      final sent = db.photos.values.single;
      expect(sent.to, ['uid2']);
      expect(sent.label, const PhotoLabel.session(25));
      expect(sent.caption, 'xong chương 3');
      final bytes = db.images[sent.id]!;
      expect(bytes.length, lessThanOrEqualTo(PhotoPrep.maxBytes));
      expect(img.decodeJpg(bytes)!.width, lessThanOrEqualTo(PhotoPrep.maxSide));
      expect(find.text(AppStrings.postSent), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      // The browser's own file window must not count as leaving Focus.
      expect(container.read(webBlurHoldProvider).held, isTrue);
      container.read(webBlurHoldProvider).focused();
      expect(container.read(webBlurHoldProvider).held, isFalse);
    });

    testWidgets('the camera: shoot, send, and it is turned off', (tester) async {
      await world();
      await recentSession();
      final camera = FakeCamera();
      await open(tester, camera: camera);
      await tapButton(tester, WebMoments.take);
      await tapButton(tester, WebMoments.openCamera);
      expect(find.text('camera preview'), findsOneWidget);
      await tapButton(tester, WebMoments.shutter);
      expect(camera.closed, isTrue);
      await tapButton(tester, AppStrings.postSend);
      expect(db.photos, hasLength(1));
    });

    testWidgets('no camera: it says so and a file still works', (tester) async {
      await world();
      await recentSession();
      await open(tester, camera: FakeCamera(works: false));
      await tapButton(tester, WebMoments.take);
      await tapButton(tester, WebMoments.openCamera);
      expect(find.text(WebMoments.cameraFailed), findsOneWidget);
      await tapButton(tester, WebMoments.pickFile);
      await tapButton(tester, AppStrings.postSend);
      expect(db.photos, hasLength(1));
    });

    testWidgets('permission denied and no camera: one line each, the file button leads', (
      tester,
    ) async {
      await world();
      await recentSession();
      for (final (refusal, line) in [
        (CameraStart.denied, WebMoments.cameraDenied),
        (CameraStart.missing, WebMoments.cameraMissing),
      ]) {
        await open(tester, camera: FakeCamera(works: false, refusal: refusal));
        await tapButton(tester, WebMoments.take);
        await tapButton(tester, WebMoments.openCamera);
        expect(find.text(line), findsOneWidget);
        final file = tester.widget<WebButton>(find.widgetWithText(WebButton, WebMoments.pickFile));
        expect(file.kind, WebButtonKind.primary);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    });

    test('the browser error names become the right line', () {
      expect(cameraStartFromError('NotAllowedError: Permission denied'), CameraStart.denied);
      expect(
        cameraStartFromError('NotFoundError: Requested device not found'),
        CameraStart.missing,
      );
      expect(cameraStartFromError('NotReadableError: in use'), CameraStart.failed);
    });

    testWidgets('a file that cannot be read says why, and nothing can be sent', (tester) async {
      await world();
      await recentSession();
      final heic = Uint8List.fromList([0, 0, 0, 28, ...'ftypheic'.codeUnits, 0, 0, 0, 0]);
      for (final (bytes, line) in [
        (Uint8List.fromList(List.filled(100, 7)), WebMoments.pictureUnreadable),
        (heic, WebMoments.pictureHeic),
        (Uint8List(WebPictures.maxInput + 1), WebMoments.pictureTooLarge),
      ]) {
        await open(tester, picked: bytes);
        await tapButton(tester, WebMoments.take);
        await tapButton(tester, WebMoments.pickFile);
        expect(find.text(line), findsOneWidget);
        final send = tester.widget<WebButton>(find.widgetWithText(WebButton, AppStrings.postSend));
        expect(send.onPressed, isNull);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
      expect(db.photos, isEmpty);
    });

    testWidgets('closing the window turns the camera off', (tester) async {
      await world();
      await recentSession();
      final camera = FakeCamera();
      await open(tester, camera: camera);
      await tapButton(tester, WebMoments.take);
      await tapButton(tester, WebMoments.openCamera);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(camera.closed, isTrue);
    });

    testWidgets('ten a day at most', (tester) async {
      await world();
      await recentSession();
      for (var i = 0; i < 10; i++) {
        moment(
          'mine$i',
          owner: 'uid1',
          to: ['uid2'],
          age: Duration(minutes: i + 1),
        );
      }
      await open(tester);
      await tapButton(tester, WebMoments.take);
      await tapButton(tester, WebMoments.pickFile);
      await tapButton(tester, AppStrings.postSend);
      expect(find.text(AppStrings.postDailyLimit), findsOneWidget);
      expect(db.photos, hasLength(10));
    });
  });

  group('keyboard', () {
    testWidgets('Tab reaches the camera button; Escape closes and gives the focus back', (
      tester,
    ) async {
      await world();
      await open(tester);
      await tabTo(tester, WebMoments.take);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(focusedLabel(), WebMoments.take);
    });

    testWidgets('moments by arrows and buttons; the focus survives the end', (tester) async {
      await world();
      moment('a', caption: 'một');
      moment('b', age: const Duration(hours: 1), caption: 'hai');
      await open(tester);
      await tabTo(tester, WebMoments.next);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('hai'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.feedEndHint), findsOneWidget);
      expect(focusedLabel(), WebMoments.previous);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('hai'), findsOneWidget);
    });

    testWidgets('a reaction and the person menu by keyboard', (tester) async {
      await world();
      moment('p1');
      await open(tester);
      await tabTo(tester, AppStrings.reactionFire);
      await press(tester, LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(db.reactions['p1']!['uid1'], ReactionKind.fire);
      expect(focusedLabel(), AppStrings.reactionFire);

      await tabTo(tester, WebMoments.options('Minh'));
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(focusedLabel(), WebMoments.options('Minh'));
    });

    testWidgets('narrow: the feed comes first and everything is reachable', (tester) async {
      await world();
      moment('p1');
      await open(tester, size: narrow);
      await tabTo(tester, AppStrings.reactionGreat);
      await tabTo(tester, AppStrings.manageSend);
    });
  });
}
