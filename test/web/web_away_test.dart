// 3.2 + 3.3 Dizzy on return (spec 038 T050..T056): the away levels and log with a fake clock, the
// tab's signs while away, the return screen with keyboard, the one clip and the notification.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/event.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/repositories/event_repository.dart';
import 'package:focus_app/data/repositories/focus_session_store.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/providers/reel_providers.dart';
import 'package:focus_app/theme/web_theme.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/data/web_away_log.dart';
import 'package:focus_app/web/dizzy/dizzy_expression.dart';
import 'package:focus_app/web/dizzy/dizzy_view.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

const _clip = Reel(
  id: 'cloud1',
  url: 'clips/cloud1.mp4',
  title: 'Clip thử',
  tags: [],
  lengthSec: 15,
  context: [ReelContext.distracted],
);

void main() {
  late DateTime now;
  late FakeTab tab;

  void wait(Duration d) => now = now.add(d);

  setUp(() async {
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 9);
    tab = FakeTab();
    await openMemoryBoxes();
    await seedStudyWeek();
    await Hive.box<dynamic>('sessions').clear();
    await Hive.box<dynamic>('events').clear();
  });
  tearDown(() async => Hive.close());

  List<AwayEntry> entries() => WebAwayLog(EventRepository()).all();

  test('the face follows the time away', () {
    AwayLevel? at(int seconds) => awayLevelOf(Duration(seconds: seconds));
    expect(at(3), isNull);
    expect(at(20), isNull, reason: 'the grace period');
    expect(at(21), AwayLevel.surprised);
    expect(at(59), AwayLevel.surprised);
    expect(at(60), AwayLevel.annoyed);
    expect(at(300), AwayLevel.annoyed);
    expect(at(301), AwayLevel.angry);
  });

  group('away log, with a fake clock', () {
    ProviderContainer started() {
      final c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          focusSessionStoreProvider.overrideWithValue(FocusSessionStore()),
          awayLogProvider.overrideWithValue(WebAwayLog(EventRepository())),
          screenAwakeProvider.overrideWithValue((_) async {}),
        ],
      );
      addTearDown(c.dispose);
      c
          .read(focusSessionProvider.notifier)
          .start(habit: HabitRepository().getById('h1')!, minutes: 25);
      return c;
    }

    void leaveFor(ProviderContainer c, Duration d) {
      c.read(focusSessionProvider.notifier).onAppHidden();
      wait(d);
      c.read(focusSessionProvider.notifier).onAppResumed();
    }

    test('one entry per absence: when, how long, which face', () async {
      final c = started();
      wait(const Duration(minutes: 2));
      final left = now;
      leaveFor(c, const Duration(minutes: 4, seconds: 12));
      await Future<void>.delayed(Duration.zero);
      final entry = entries().single;
      expect(entry.leftAt, left);
      expect(entry.seconds, 252);
      expect(entry.level, AwayLevel.annoyed);
      expect(entry.action, isNull);
      expect(entry.sessionId, c.read(focusSessionProvider.notifier).sessionId);
    });

    test('within the grace period: logged without a face; under 3 s: not at all', () async {
      final c = started();
      leaveFor(c, const Duration(seconds: 2));
      expect(entries(), isEmpty);
      leaveFor(c, const Duration(seconds: 15));
      await Future<void>.delayed(Duration.zero);
      expect(entries().single.level, isNull);
    });

    test('a laptop asleep past the end counts only the session time', () async {
      final c = started();
      wait(const Duration(minutes: 20));
      leaveFor(c, const Duration(hours: 3));
      await Future<void>.delayed(Duration.zero);
      expect(entries().single.seconds, 5 * 60);
      expect(c.read(focusSessionProvider).phase, FocusPhase.finished);
    });

    test('a paused session logs nothing', () {
      final c = started();
      c.read(focusSessionProvider.notifier).togglePause();
      leaveFor(c, const Duration(minutes: 10));
      expect(entries(), isEmpty);
    });

    test('the phone choice events are not written', () {
      final c = started();
      leaveFor(c, const Duration(minutes: 2));
      final types = EventRepository().getAll().map((e) => e.type);
      expect(types, isNot(contains(EventType.choseStudy)));
    });
  });

  Future<ProviderContainer> openRunning(
    WidgetTester tester, {
    Size size = desktop,
    bool still = true,
    List<Reel>? reels,
  }) async {
    await pumpWeb(
      tester,
      size: size,
      still: still,
      overrides: [
        clockProvider.overrideWithValue(() => now),
        tabPresenceProvider.overrideWithValue(tab),
        screenAwakeProvider.overrideWithValue((_) async {}),
        reelsBaseUrlProvider.overrideWithValue(reels == null ? '' : 'https://clips.test'),
        if (reels != null) availableReelsProvider.overrideWith((ref) async => reels),
      ],
    );
    final c = ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
    c
        .read(focusSessionProvider.notifier)
        .start(habit: HabitRepository().getById('h1')!, minutes: 25);
    await tester.pump(const Duration(milliseconds: 300));
    return c;
  }

  Future<void> openSettings(WidgetTester tester) async {
    ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)))
        .read(webRouterProvider)
        .go(WebRoutes.settings);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> away(WidgetTester tester, Duration d) async {
    tab.hide();
    await tester.pump();
    wait(d);
    tab.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('away: the tab says Dizzy is waiting; back: face, time away and time left', (
    tester,
  ) async {
    await openRunning(tester);
    tab.hide();
    await tester.pump();
    expect(tab.title, 'Dizzy vẫn ở đây nè');
    wait(const Duration(minutes: 4, seconds: 12));
    tab.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tab.title, isNull);
    expect(find.text('Bạn đi mất 4 phút 12 giây'), findsOneWidget);
    expect(find.text('Đồng hồ Focus vẫn chạy, còn 20:48.'), findsOneWidget);
    // The overlay's Dizzy is above the one on the Focus page.
    final face = tester.widget<DizzyView>(find.byType(DizzyView).last);
    expect(face.expression, DizzyExpression.annoyed);
    expect(find.text('Xem reels lấy động lực'), findsNothing, reason: 'no clip host');
  });

  testWidgets('nothing after a short absence or while paused', (tester) async {
    final c = await openRunning(tester);
    await away(tester, const Duration(seconds: 20));
    expect(find.textContaining('Bạn đi mất'), findsNothing);

    c.read(focusSessionProvider.notifier).togglePause();
    tab.hide();
    await tester.pump();
    expect(tab.title, isNull);
    wait(const Duration(minutes: 10));
    tab.show();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Bạn đi mất'), findsNothing);
  });

  testWidgets('window blur: ignored within the grace period, counted beyond it', (tester) async {
    final c = await openRunning(tester);
    tab.blur();
    wait(const Duration(seconds: 20));
    await tester.pump(const Duration(seconds: 20));
    tab.focus();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Bạn đi mất'), findsNothing);
    expect(c.read(focusSessionProvider).totalAway, Duration.zero);
    expect(c.read(focusSessionProvider).distractionCount, 0);
    expect(entries(), isEmpty);
    expect(tab.title, isNull);

    tab.blur();
    wait(const Duration(seconds: 90));
    await tester.pump(const Duration(seconds: 90));
    expect(tab.title, 'Dizzy vẫn ở đây nè');
    tab.focus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bạn đi mất 1 phút 30 giây'), findsOneWidget);
    expect(c.read(focusSessionProvider).totalAway, const Duration(seconds: 90));
    expect(entries().single.seconds, 90);
    expect(entries().single.level, AwayLevel.annoyed);
    expect(tab.title, isNull);
  });

  testWidgets('blur then a hidden tab is one absence, from the blur', (tester) async {
    await openRunning(tester);
    tab.blur();
    wait(const Duration(seconds: 10));
    tab.hide();
    wait(const Duration(seconds: 30));
    tab.show();
    tab.focus();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bạn đi mất 40 giây'), findsOneWidget);
    expect(entries(), hasLength(1));
  });

  testWidgets('blur from the app itself, or while paused, is not leaving', (tester) async {
    final c = await openRunning(tester);
    final hold = c.read(webBlurHoldProvider);
    await hold.during(() async {
      tab.blur();
      wait(const Duration(minutes: 1));
    });
    tab.focus();
    await tester.pump(const Duration(milliseconds: 400));
    // A dialog of the app takes no focus from the window, so nothing is reported for it.
    expect(find.textContaining('Bạn đi mất'), findsNothing);

    c.read(focusSessionProvider.notifier).togglePause();
    tab.blur();
    wait(const Duration(minutes: 3));
    tab.focus();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Bạn đi mất'), findsNothing);
    expect(entries(), isEmpty);
  });

  testWidgets('the time runs out on a window without the focus: that time is away', (tester) async {
    final c = await openRunning(tester);
    wait(const Duration(minutes: 20));
    tab.blur();
    wait(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 30));
    final state = c.read(focusSessionProvider);
    expect(state.phase, FocusPhase.finished);
    expect(state.totalAway, const Duration(minutes: 5));
    expect(find.textContaining('Bạn đi mất'), findsNothing);
  });

  testWidgets('one notification for an absence that starts as a blur', (tester) async {
    tab.permission = NotifyPermission.granted;
    await openRunning(tester);
    await openSettings(tester);
    await tester.tap(find.text('Cho phép thông báo'));
    await tester.pump(const Duration(milliseconds: 400));
    tab.blur();
    await tester.pump(const Duration(minutes: 3));
    expect(tab.notes, hasLength(1));
    tab.hide();
    await tester.pump(const Duration(minutes: 3));
    expect(tab.notes, hasLength(1));
    tab.show();
    await tester.pump(const Duration(milliseconds: 400));
  });

  test('a clip server on this computer is allowed only outside a release build', () {
    expect(cloudEnabled('https://clips.test', release: true), isTrue);
    expect(cloudEnabled('http://127.0.0.1:8788', release: false), isTrue);
    expect(cloudEnabled('http://localhost:8788', release: false), isTrue);
    expect(cloudEnabled('http://127.0.0.1:8788', release: true), isFalse);
    expect(cloudEnabled('http://clips.test', release: false), isFalse);
    expect(cloudEnabled('', release: false), isFalse);
  });

  test('the display font takes the optical size of the text, so "DisGret" keeps its i', () {
    double? opsz(double size) =>
        WebType.display(size).fontVariations!.firstWhere((v) => v.axis == 'opsz').value;
    expect(opsz(22), 22, reason: 'the logo');
    expect(opsz(8), 12);
    expect(opsz(190), 96);
  });

  testWidgets('the time ran out while away: no return screen, the tab is put back', (tester) async {
    final c = await openRunning(tester);
    await away(tester, const Duration(minutes: 40));
    expect(c.read(focusSessionProvider).phase, FocusPhase.finished);
    expect(find.textContaining('Bạn đi mất'), findsNothing);
    expect(tab.title, isNull);
  });

  testWidgets('keyboard: focus starts on "Quay lại học", stays inside, Escape goes to the timer', (
    tester,
  ) async {
    await openRunning(tester);
    await away(tester, const Duration(seconds: 45));
    expect(find.text('Bạn đi mất 45 giây'), findsOneWidget);
    expect(focusedLabel(), 'Quay lại học');
    // The test host is not a browser, so the web's own default has to be checked on the route.
    final route = ModalRoute.of(tester.element(find.text('Bạn đi mất 45 giây')))!;
    expect(route.traversalEdgeBehavior, TraversalEdgeBehavior.closedLoop);
    for (var i = 0; i < 6; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedLabel(), 'Quay lại học', reason: 'the only control: Tab cannot leave');
    }
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.textContaining('Bạn đi mất'), findsNothing);
    expect(focusedLabel(), 'Tạm dừng');
    expect(entries().single.action, AwayAction.study);
  });

  testWidgets('Enter and Space press "Quay lại học", also from another tab of the app', (
    tester,
  ) async {
    await openRunning(tester, size: narrow);
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      await away(tester, const Duration(seconds: 30));
      await press(tester, key);
      expect(find.textContaining('Bạn đi mất'), findsNothing);
      expect(focusedLabel(), 'Tạm dừng');
    }
    expect(entries().where((e) => e.action == AwayAction.study), hasLength(2));
  });

  testWidgets('a reload after a long time shows Dizzy too', (tester) async {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        focusSessionStoreProvider.overrideWithValue(FocusSessionStore()),
        awayLogProvider.overrideWithValue(WebAwayLog(EventRepository())),
        screenAwakeProvider.overrideWithValue((_) async {}),
      ],
    );
    c
        .read(focusSessionProvider.notifier)
        .start(habit: HabitRepository().getById('h1')!, minutes: 25);
    c.read(focusSessionProvider.notifier).onAppHidden();
    c.dispose();
    wait(const Duration(minutes: 6));

    await pumpWeb(
      tester,
      overrides: [
        clockProvider.overrideWithValue(() => now),
        tabPresenceProvider.overrideWithValue(tab),
        screenAwakeProvider.overrideWithValue((_) async {}),
      ],
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bạn đi mất 6 phút'), findsOneWidget);
  });

  testWidgets('with motion on, the screen fades in and the exit is quick', (tester) async {
    await openRunning(tester, still: false);
    tab.hide();
    wait(const Duration(minutes: 6));
    tab.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(of: find.textContaining('Bạn đi mất'), matching: find.byType(FadeTransition))
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 300));
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.textContaining('Bạn đi mất'), findsNothing);
    ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)))
        .read(focusSessionProvider.notifier)
        .reset();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('one clip: the clock waits, and the page returns to Focus when it ends', (
    tester,
  ) async {
    final player = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = player;
    final c = await openRunning(tester, reels: const [_clip]);
    await away(tester, const Duration(minutes: 2));
    await tester.tap(find.text('Xem reels lấy động lực'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(player.createdAssets, ['https://clips.test/clips/cloud1.mp4']);
    expect(player.playingAssets, hasLength(1));
    expect(c.read(focusSessionProvider).isPaused, isTrue);
    expect(focusedLabel(), 'Quay lại học');

    player.complete('https://clips.test/clips/cloud1.mp4');
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Một clip, rồi học tiếp'), findsNothing);
    expect(c.read(focusSessionProvider).isPaused, isFalse);
    expect(player.createdAssets, hasLength(1), reason: 'exactly one clip');
    expect(entries().single.action, AwayAction.reel);
    expect(EventRepository().getAll().where((e) => e.type == EventType.reelWatched), hasLength(1));
  });

  testWidgets('a clip the browser cannot open still offers "Quay lại học"', (tester) async {
    final player = FakeVideoPlayerPlatform()
      ..failingAssets.add('https://clips.test/clips/cloud1.mp4');
    VideoPlayerPlatform.instance = player;
    final c = await openRunning(tester, reels: const [_clip]);
    await away(tester, const Duration(minutes: 2));
    await tester.tap(find.text('Xem reels lấy động lực'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Clip này chưa mở được. Bạn quay lại học nhé.'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.text('Một clip, rồi học tiếp'), findsNothing);
    expect(c.read(focusSessionProvider).isPaused, isFalse);
  });

  testWidgets('notification: never asked on its own; asked from settings, sent once', (
    tester,
  ) async {
    await openRunning(tester);
    await away(tester, const Duration(seconds: 5));
    tab.hide();
    await tester.pump(const Duration(minutes: 3));
    expect(tab.notes, isEmpty);
    expect(tab.asked, 0);
    tab.show();
    await tester.pump();

    await openSettings(tester);
    await tabTo(tester, 'Cho phép thông báo');
    await press(tester, LogicalKeyboardKey.enter);
    expect(tab.asked, 1);
    expect(find.text('Thông báo đang bật.'), findsOneWidget);
    expect(focusedLabel(), 'Tắt thông báo');

    tab.hide();
    await tester.pump(const Duration(minutes: 1));
    expect(tab.notes, isEmpty);
    await tester.pump(const Duration(minutes: 5));
    expect(tab.notes, ['Dizzy vẫn ở đây nè']);
    tab.show();
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('a blocked browser permission is explained, with no button', (tester) async {
    tab.permission = NotifyPermission.denied;
    await openRunning(tester);
    await openSettings(tester);
    expect(find.textContaining('Trình duyệt đang chặn thông báo'), findsOneWidget);
    expect(find.text('Cho phép thông báo'), findsNothing);
  });
}
