// 1.4 Widget tests for the motivation step (specs 002 and 028) with the fake video player.
// Replaces the old reels feed tests; layout, background-save and small-screen cases moved here.
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/event.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/event_repository.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/main_shell.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/gradient_pill_button.dart';
import 'package:focus_app/widgets/reels_done_view.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const String _r1 = 'assets/reels/r1.mp4';
const String _r3 = 'assets/reels/r3.mp4';
const String _r5 = 'assets/reels/r5.mp4';
const String _r6 = 'assets/reels/r6.mp4';

// "Career" profile: r1, r3, r5 match (3 points), r2 and r4 do not (1 point).
const String _titleR1 = 'Bạn đủ thông minh để thay đổi';
const String _titleR3 = 'Làm nhiều hơn người khác';

final Finder _stageFinder = find.byKey(const ValueKey('reel-stage'));

Future<void> _seedProfile([List<MotivationType> types = const [MotivationType.career]]) =>
    ProfileRepository().completeOnboarding(
      UserProfile(motivationTypes: types, preferredReelLength: 30),
    );

/// A goal and a 25-minute habit, so the Hôm nay plan can start a session.
Future<void> _seedPlan() async {
  await GoalRepository().save(const Goal(id: 'g1', title: 'Mục tiêu', reason: 'Lý do'));
  await HabitRepository().save(
    const Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25),
  );
}

/// Opens the motivation step as "Bắt đầu" on Hôm nay does (push, so Back returns).
Future<void> _pushMotivation(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(MainShell)))
      .push(AppRoutes.motivationFor(ReelContext.start));
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, {Size size = smallPhone, List<Reel>? reels}) async {
  await pumpApp(tester, size: size, reels: reels);
  await _pushMotivation(tester);
}

/// Leaves the step with system Back: the screen has no close button.
Future<void> _close(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Drags the reel down: the next one, or the closing screen after the last.
Future<void> _swipeDown(WidgetTester tester) async {
  await tester.drag(_stageFinder, const Offset(0, 300));
  await tester.pumpAndSettle();
}

Future<void> _goStudy(WidgetTester tester) => tapAndSettle(tester, find.text('Vào học thôi'));

/// Lets the fake clock pass one video position update (500 ms).
Future<void> _tickVideo(WidgetTester tester) => tester.pump(const Duration(milliseconds: 600));

/// Watches [asset] up to [seconds].
Future<void> _watch(
  WidgetTester tester,
  FakeVideoPlayerPlatform player,
  String asset,
  int seconds,
) async {
  player.setPosition(asset, Duration(seconds: seconds));
  await _tickVideo(tester);
}

List<Event> _events(EventType type) =>
    EventRepository().getAll().where((event) => event.type == type).toList();

List<Event> _watchEvents() => _events(EventType.reelWatched);

/// Opens the step after a distraction, from a running session.
Future<void> _openDistracted(WidgetTester tester) async {
  await _seedProfile();
  await _seedPlan();
  await pumpApp(tester);
  await holdToStart(tester);
  await _goStudy(tester);
  GoRouter.of(tester.element(find.text('Thời gian còn lại')))
      .go(AppRoutes.motivationFor(ReelContext.distracted));
  await tester.pumpAndSettle();
}

void main() {
  late FakeVideoPlayerPlatform player;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    player = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = player;
  });

  tearDown(() async {
    await Hive.close();
  });

  group('Whole video on a blurred background', () {
    const phone = Size(411, 914);
    const portrait = Size(720, 1280);
    const fourFive = Size(720, 900);
    const square = Size(720, 720);
    const landscape = Size(960, 720);

    Future<void> openWithVideo(
      WidgetTester tester,
      Size videoSize, {
      Size screen = phone,
      List<MotivationType> types = const [MotivationType.career],
    }) async {
      player = FakeVideoPlayerPlatform(videoSize: videoSize);
      VideoPlayerPlatform.instance = player;
      await _seedProfile(types);
      await _open(tester, size: screen);
    }

    Rect videoRect(WidgetTester tester) => tester.getRect(find.byType(AspectRatio));
    Rect stageRect(WidgetTester tester) => tester.getRect(_stageFinder);

    for (final videoSize in [portrait, fourFive, square, landscape]) {
      testWidgets('Video ${videoSize.width.toInt()}x${videoSize.height.toInt()} '
          'fills the width, keeps its ratio, stays inside the page', (tester) async {
        await openWithVideo(tester, videoSize);

        final video = videoRect(tester);
        final page = stageRect(tester);
        expect(video.width, moreOrLessEquals(page.width));
        expect(video.width / video.height, moreOrLessEquals(videoSize.aspectRatio));
        expect(video.top, greaterThanOrEqualTo(page.top));
        expect(video.bottom, lessThanOrEqualTo(page.bottom));
      });
    }

    testWidgets('A video taller than the page fits its height', (tester) async {
      await openWithVideo(tester, const Size(720, 2000));

      final video = videoRect(tester);
      final page = stageRect(tester);
      expect(video.height, moreOrLessEquals(page.height));
      expect(video.center.dx, moreOrLessEquals(page.center.dx));
    });

    testWidgets('A 9:16 video has no room to avoid the text, so it stays centred', (tester) async {
      await openWithVideo(tester, portrait);

      expect(videoRect(tester).center.dy, moreOrLessEquals(stageRect(tester).center.dy));
    });

    for (final videoSize in [fourFive, square, landscape]) {
      testWidgets('Video ${videoSize.width.toInt()}x${videoSize.height.toInt()} '
          'is centred and not covered by the title', (tester) async {
        await openWithVideo(tester, videoSize);

        final video = videoRect(tester);
        expect(video.center.dy, moreOrLessEquals(stageRect(tester).center.dy));
        expect(video.bottom, lessThanOrEqualTo(tester.getTopLeft(find.text(_titleR1)).dy));
      });
    }

    testWidgets('A 3:4 video is lifted just enough to clear the title', (tester) async {
      await openWithVideo(tester, const Size(720, 960));

      final video = videoRect(tester);
      expect(video.center.dy, lessThan(stageRect(tester).center.dy));
      expect(video.top, greaterThanOrEqualTo(stageRect(tester).top));
      expect(video.bottom, lessThanOrEqualTo(tester.getTopLeft(find.text(_titleR1)).dy));
    });

    testWidgets('A two-line title on a small phone does not cover a square video', (tester) async {
      const longTitle = 'Theo đuổi ước mơ, đừng chạy theo người';

      await openWithVideo(tester, square, screen: smallPhone, types: const [MotivationType.money]);

      final titleRect = tester.getRect(find.text(longTitle));
      expect(titleRect.height, greaterThan(40), reason: 'The title must wrap');
      expect(videoRect(tester).bottom, lessThanOrEqualTo(titleRect.top));
    });

    testWidgets('Blur and main video share one controller; the next reel is preloaded', (
      tester,
    ) async {
      await openWithVideo(tester, square);

      final views = tester.widgetList<VideoPlayer>(find.byType(VideoPlayer)).toList();
      expect(views, hasLength(2));
      expect(identical(views.first.controller, views.last.controller), isTrue);
      expect(find.byType(ImageFiltered), findsOneWidget);
      expect(player.createdAssets, [_r1, _r3], reason: 'Current reel and the preloaded next one');
    });

    testWidgets('The blur sits under the main video with a 45% black scrim', (tester) async {
      await openWithVideo(tester, square);

      final scrim = find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == AppColors.reelBlurScrim,
      );
      expect(scrim, findsOneWidget);
      expect(AppColors.reelBlurScrim.a, moreOrLessEquals(0.45, epsilon: 0.01));
      expect(tester.getRect(scrim), stageRect(tester));
    });

    testWidgets('Tapping the blurred area outside the video pauses and resumes', (tester) async {
      await openWithVideo(tester, landscape);
      final blurArea = Offset(stageRect(tester).center.dx, videoRect(tester).top - 60);

      await tester.tapAt(blurArea);
      await tester.pump();
      expect(player.playingAssets, isEmpty);
      expect(find.byIcon(AppIcons.play), findsNWidgets(2), reason: 'Paused icon and button icon');

      await tester.tapAt(blurArea);
      await tester.pump();
      expect(player.playingAssets, [_r1]);
      expect(find.byIcon(AppIcons.play), findsOneWidget, reason: 'Only the button icon');
    });
  });

  group('US1: a bounded dose before studying', () {
    testWidgets('Full screen: the title and one button, no top bar and no feed', (tester) async {
      await _seedProfile();
      await _open(tester);

      expect(find.text(_titleR1), findsOneWidget);
      expect(find.text('Vào học thôi'), findsOneWidget);
      expect(find.byType(GradientPillButton), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      for (final gone in ['1/3', 'Bỏ qua', 'Tiếp', 'Sự nghiệp', 'clip tiếp theo']) {
        expect(find.textContaining(gone), findsNothing);
      }
      expect(find.byType(PageView), findsNothing);
      expect(find.byType(Scrollable), findsNothing, reason: 'No scrollable list of reels');
      expect(player.playingAssets, [_r1]);
      expect(player.isLooping(_r1), isFalse, reason: 'No loop');
      expect(player.liveAssets, unorderedEquals([_r1, _r3]), reason: 'Only the next preloaded');
    });

    testWidgets('Dragging down plays the next reel, frees the old one, preloads one more', (
      tester,
    ) async {
      await _seedProfile();
      await _open(tester);

      await _swipeDown(tester);

      expect(find.text(_titleR3), findsOneWidget);
      expect(player.playingAssets, [_r3]);
      expect(player.liveAssets, unorderedEquals([_r3, _r5]), reason: 'r1 must be freed');
    });

    testWidgets('A drag starting on the title also moves on', (tester) async {
      await _seedProfile();
      await _open(tester);

      await tester.drag(find.text(_titleR1), const Offset(0, 200));
      await tester.pumpAndSettle();

      expect(find.text(_titleR3), findsOneWidget);
    });

    testWidgets('Up, sideways and short drags change nothing', (tester) async {
      await _seedProfile();
      await _open(tester);

      for (final offset in const [Offset(0, -400), Offset(-300, 0), Offset(0, 40)]) {
        await tester.drag(_stageFinder, offset);
        await tester.pumpAndSettle();
      }

      expect(find.text(_titleR1), findsOneWidget);
      expect(player.playingAssets, [_r1]);
    });

    testWidgets('A quick short fling down moves on', (tester) async {
      await _seedProfile();
      await _open(tester);

      await tester.fling(_stageFinder, const Offset(0, 50), 900);
      await tester.pumpAndSettle();

      expect(find.text(_titleR3), findsOneWidget);
    });

    testWidgets('There is no way back to the previous reel', (tester) async {
      await _seedProfile();
      await _open(tester);
      await _swipeDown(tester);

      await tester.drag(_stageFinder, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.text(_titleR3), findsOneWidget);
    });

    testWidgets('The incoming reel slides in from the top', (tester) async {
      await _seedProfile();
      await _open(tester);
      // pumpApp removes animations; this test needs them back.
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pump();

      await tester.drag(_stageFinder, const Offset(0, 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(find.byType(AspectRatio)).dy, lessThan(0));

      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getTopLeft(find.byType(AspectRatio)).dy, greaterThanOrEqualTo(0));
    });

    testWidgets('With animations removed the next reel appears in place', (tester) async {
      await _seedProfile();
      await _open(tester);

      await tester.drag(_stageFinder, const Offset(0, 300));
      await tester.pump();

      expect(tester.getTopLeft(find.byType(AspectRatio)).dy, greaterThanOrEqualTo(0));
    });

    testWidgets('Screen readers can move on with the action "Clip kế tiếp"', (tester) async {
      final semantics = tester.ensureSemantics();
      await _seedProfile();
      await _open(tester);

      final node = tester.getSemantics(find.text(_titleR1));
      final id = CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'Clip kế tiếp'),
      );
      expect(node.getSemanticsData().customSemanticsActionIds, [id]);
      node.owner!.performAction(node.id, SemanticsAction.customAction, id);
      await tester.pumpAndSettle();

      expect(find.text(_titleR3), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('Tap pauses at once, tap again resumes', (tester) async {
      await _seedProfile();
      await _open(tester);
      final center = tester.getCenter(_stageFinder);

      await tester.tapAt(center);
      await tester.pump();
      expect(player.playingAssets, isEmpty);
      expect(find.byIcon(AppIcons.play), findsNWidgets(2), reason: 'Paused icon and button icon');

      await tester.tapAt(center);
      await tester.pump();
      expect(player.playingAssets, [_r1]);
    });

    testWidgets('A finished reel stays on screen: no restart, no moving on by itself', (
      tester,
    ) async {
      await _seedProfile();
      await _open(tester);

      await finishReel(tester);
      await tester.pump(const Duration(seconds: 30));

      expect(player.playingAssets, isEmpty, reason: 'The reel does not restart');
      expect(find.text(_titleR1), findsOneWidget);
      expect(find.byType(ReelsDoneView), findsNothing);
      expect(find.byIcon(AppIcons.play), findsOneWidget, reason: 'Only the button icon');

      await tester.tapAt(tester.getTopLeft(_stageFinder) + const Offset(40, 200));
      await tester.pump();
      expect(player.playingAssets, isEmpty);
    });

    testWidgets('After the third reel: the closing screen, never a fourth reel', (tester) async {
      await _seedProfile();
      await _open(tester);

      for (var i = 0; i < 3; i++) {
        await _swipeDown(tester);
      }

      expect(find.byType(ReelsDoneView), findsOneWidget);
      expect(find.text('Đủ liều rồi, vào việc thôi'), findsOneWidget);
      expect(find.textContaining('Bạn đã xem 3 clip.'), findsOneWidget);
      expect(find.text('Bắt đầu 5 phút'), findsOneWidget);
      expect(find.text('Để sau'), findsOneWidget);
      expect(find.text('Vào học thôi'), findsNothing);
      expect(player.playingAssets, isEmpty);
      expect(player.createdAssets.toSet(), {_r1, _r3, _r5}, reason: 'Never more than 3 reels');

      await tester.drag(find.byType(ReelsDoneView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.byType(ReelsDoneView), findsOneWidget, reason: 'No gesture brings a reel back');
      expect(tester.takeException(), isNull);
    });

    testWidgets('The last reel playing to its end also closes the dose', (tester) async {
      await _seedProfile();
      final two = testReels.where((reel) => reel.id == 'r1' || reel.id == 'r3').toList();
      await _open(tester, reels: two);

      await _swipeDown(tester);
      await finishReel(tester);

      expect(find.textContaining('Bạn đã xem 2 clip.'), findsOneWidget);
    });

    testWidgets('"Bắt đầu 5 phút" starts a 5-minute session', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _swipeDown(tester);
      }

      await tapAndSettle(tester, find.text('Bắt đầu 5 phút'));

      expect(find.text('05:00'), findsOneWidget);
      expect(player.liveAssets, isEmpty);
    });

    testWidgets('"Để sau" returns to Hôm nay without a session', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        await _swipeDown(tester);
      }

      await tapAndSettle(tester, find.text('Để sau'));

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Thời gian còn lại'), findsNothing);
      expect(player.liveAssets, isEmpty);
    });

    testWidgets('"Vào học thôi" mid-reel starts the planned session', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await _watch(tester, player, _r1, 4);
      await _goStudy(tester);

      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('Ôn bài'), findsOneWidget);
      expect(player.liveAssets, isEmpty, reason: 'Leaving frees every video');
    });

    testWidgets('A video that fails keeps the title and the button; dragging moves on', (
      tester,
    ) async {
      await _seedProfile();
      player.failingAssets.add(_r1);
      await _open(tester);

      expect(find.text('Không phát được video này.'), findsOneWidget);
      expect(find.text('Vào học thôi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _swipeDown(tester);
      expect(player.playingAssets, [_r3]);
    });

    testWidgets('The last reel failing closes the dose', (tester) async {
      await _seedProfile();
      player.failingAssets.add(_r5);
      await _open(tester);

      await _swipeDown(tester);
      await _swipeDown(tester);

      expect(find.byType(ReelsDoneView), findsOneWidget);
    });

    testWidgets('Leaving frees every video; opening again starts a new dose', (tester) async {
      await _seedProfile();
      await _open(tester);

      await _close(tester);
      expect(find.byType(MainShell), findsOneWidget);
      expect(player.playingAssets, isEmpty, reason: 'No sound after leaving');
      expect(player.liveAssets, isEmpty);

      await _pushMotivation(tester);
      expect(player.playingAssets, hasLength(1));
    });

    testWidgets('System Back returns to Hôm nay without a session', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await _close(tester);

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Thời gian còn lại'), findsNothing);
      expect(player.liveAssets, isEmpty);
    });

    testWidgets('No reel matches: the session starts directly', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester, reels: const []);

      expect(find.text('25:00'), findsOneWidget);
      expect(_events(EventType.motivationSkipped), isEmpty);
    });
  });

  group('Content and recommendation', () {
    testWidgets('No like, comment, share, save or count', (tester) async {
      await _seedProfile();
      await _open(tester);

      expect(find.byType(Icon), findsNWidgets(2), reason: 'Only the icons of the button');
      for (final word in ['Thích', 'Bình luận', 'Chia sẻ', 'Lưu']) {
        expect(find.textContaining(word), findsNothing);
        expect(find.byTooltip(word), findsNothing);
      }
    });

    testWidgets('A profile with no matching tag still gets reels', (tester) async {
      await _seedProfile(const [MotivationType.family]);
      await _open(tester);

      expect(player.playingAssets, hasLength(1));
      expect(find.text('Chưa có reel phù hợp.'), findsNothing);
    });

    testWidgets('Opening again recomputes: the reel just watched moves down', (tester) async {
      await _seedProfile();
      await _open(tester);

      await _watch(tester, player, _r1, 7);
      await _close(tester);
      await _pushMotivation(tester);

      expect(find.text(_titleR3), findsOneWidget);
      expect(player.playingAssets, [_r3]);
    });

    testWidgets('The longest title does not overflow a small phone', (tester) async {
      await _seedProfile(const [MotivationType.money]);
      await _open(tester);

      expect(find.text('Theo đuổi ước mơ, đừng chạy theo người'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (var i = 0; i < 3; i++) {
        await _swipeDown(tester);
      }
      expect(tester.takeException(), isNull, reason: 'The closing screen fits too');
    });
  });

  group('US2: one reel after a distraction', () {
    testWidgets('Exactly one reel, the pinned one; dragging does nothing', (tester) async {
      await _openDistracted(tester);

      expect(find.text('Get back to work!'), findsOneWidget);
      expect(player.playingAssets, [_r6]);
      expect(player.liveAssets, [_r6], reason: 'Nothing to preload');

      await _swipeDown(tester);
      expect(find.text('Get back to work!'), findsOneWidget);
      expect(find.byType(ReelsDoneView), findsNothing);
    });

    testWidgets('The finished reel stays; "Vào học thôi" resumes the session', (tester) async {
      await _openDistracted(tester);

      await finishReel(tester);
      expect(find.byType(ReelsDoneView), findsNothing);
      expect(find.text('Bắt đầu 5 phút'), findsNothing);

      await _goStudy(tester);
      expect(find.text('Thời gian còn lại'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget, reason: 'Fake clock did not move');
    });

    testWidgets('System Back returns to the running session', (tester) async {
      await _openDistracted(tester);

      await _close(tester);

      expect(find.text('Thời gian còn lại'), findsOneWidget);
    });

    testWidgets('No reel for the context: straight back to the session', (tester) async {
      await _seedProfile();
      await _seedPlan();
      final startOnly = testReels.where((reel) => reel.id == 'r1').toList();
      await pumpApp(tester, reels: startOnly);
      await holdToStart(tester);
      await _goStudy(tester);

      GoRouter.of(tester.element(find.text('Thời gian còn lại')))
          .go(AppRoutes.motivationFor(ReelContext.distracted));
      await tester.pumpAndSettle();

      expect(find.text('Thời gian còn lại'), findsOneWidget);
    });
  });

  group('US3: watch and skip records', () {
    testWidgets('Starting after a finished reel: completed, startedFocus, no skip', (tester) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await _watch(tester, player, _r1, 9);
      await finishReel(tester);
      await _goStudy(tester);

      final event = _watchEvents().single;
      expect(event.meta[ReelWatchMeta.reelId], 'r1');
      expect(event.meta[ReelWatchMeta.secondsWatched], 15);
      expect(event.meta[ReelWatchMeta.completed], isTrue);
      expect(event.meta[ReelWatchMeta.startedFocus], isTrue);
      expect(_events(EventType.motivationSkipped), isEmpty);
    });

    testWidgets('Swiping: one record per reel watched, startedFocus only on the last', (
      tester,
    ) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await finishReel(tester);
      await _swipeDown(tester);
      await _watch(tester, player, _r3, 6);
      await _swipeDown(tester);
      await _swipeDown(tester);
      await tapAndSettle(tester, find.text('Bắt đầu 5 phút'));

      final events = {for (final event in _watchEvents()) event.meta[ReelWatchMeta.reelId]: event};
      expect(_watchEvents(), hasLength(3));
      expect(events['r1']!.meta[ReelWatchMeta.completed], isTrue);
      expect(events['r1']!.meta.containsKey(ReelWatchMeta.startedFocus), isFalse);
      expect(events['r3']!.meta[ReelWatchMeta.secondsWatched], 6);
      expect(events['r3']!.meta.containsKey(ReelWatchMeta.startedFocus), isFalse);
      expect(events['r5']!.meta[ReelWatchMeta.startedFocus], isTrue);
    });

    testWidgets('A reel swiped away under 1 s is not recorded', (tester) async {
      await _seedProfile();
      await _open(tester);

      await _swipeDown(tester);

      expect(_watchEvents(), isEmpty);
    });

    testWidgets('"Vào học thôi" mid-reel: skip record with position, and the watch', (
      tester,
    ) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await _swipeDown(tester);
      await _watch(tester, player, _r3, 4);
      await _goStudy(tester);

      final skip = _events(EventType.motivationSkipped).single;
      expect(skip.meta, {'context': 'start', 'position': 2});
      final event = _watchEvents().single;
      expect(event.meta[ReelWatchMeta.secondsWatched], 4);
      expect(event.meta[ReelWatchMeta.startedFocus], isTrue);
    });

    testWidgets('Leaving: under 1 s is not recorded, otherwise exactly once', (tester) async {
      await _seedProfile();
      await _open(tester);
      await _close(tester);
      expect(_watchEvents(), isEmpty);

      await _pushMotivation(tester);
      expect(player.playingAssets, [_r1], reason: 'Nothing recorded, so r1 is still first');
      await _watch(tester, player, _r1, 5);
      await _close(tester);
      expect(_watchEvents().single.meta[ReelWatchMeta.secondsWatched], 5);
    });

    testWidgets('The preloaded reel does not count for the current one', (tester) async {
      await _seedProfile();
      await _open(tester);

      player.setPosition(_r3, const Duration(seconds: 9));
      await _tickVideo(tester);
      await _close(tester);

      expect(_watchEvents(), isEmpty);
    });

    testWidgets('App to background: saved at once, paused on return, never duplicated', (
      tester,
    ) async {
      await _seedPlan();
      await _seedProfile();
      await _open(tester);

      await _watch(tester, player, _r1, 6);
      hideApp(tester);
      await tester.pump();

      expect(_watchEvents().single.meta[ReelWatchMeta.secondsWatched], 6);
      expect(player.playingAssets, isEmpty);

      showApp(tester);
      await tester.pump();
      expect(player.playingAssets, isEmpty, reason: 'Stays paused on the same frame');

      await tester.tapAt(tester.getCenter(_stageFinder));
      await tester.pump();
      await _watch(tester, player, _r1, 10);
      await _goStudy(tester);

      final event = _watchEvents().single;
      expect(event.meta[ReelWatchMeta.secondsWatched], 10, reason: 'Same record, updated');
    });

    testWidgets('After a distraction: the reel is recorded without startedFocus', (tester) async {
      await _openDistracted(tester);

      await _goStudy(tester);

      // The session was started from r1; the reel after the distraction is r6.
      final event = _watchEvents().singleWhere((event) => event.meta[ReelWatchMeta.reelId] == 'r6');
      expect(event.meta.containsKey(ReelWatchMeta.startedFocus), isFalse);
      expect(
        _events(EventType.motivationSkipped).map((event) => event.meta['context']),
        isNot(contains(ReelContext.distracted)),
      );
    });
  });
}
