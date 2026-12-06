// 5.3–5.4 The mascot family (spec 020): three drawing styles chosen in Góc của Gret, friends
// earned by studying shown with their progress, and the four new emotes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/mascot_mood.dart';
import 'package:focus_app/data/mascot_species.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/gret_corner_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/gret_emote_provider.dart';
import 'package:focus_app/screens/today_screen.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/launch_overlay.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

Finder _svg(String asset) => find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture &&
      widget.bytesLoader is SvgAssetLoader &&
      (widget.bytesLoader as SvgAssetLoader).assetName == asset,
);

void main() {
  late DateTime now;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime(2026, 11, 27, 15);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  });

  tearDown(() async => Hive.close());

  Future<void> openMascots(WidgetTester tester) async {
    await pumpApp(tester, size: _phone, clock: () => now);
    await tapAndSettle(tester, find.byTooltip(AppStrings.cornerOpen));
    await tapAndSettle(tester, find.byKey(const ValueKey('corner-row-mascot')));
  }

  group('One drawing style (spec 030)', () {
    test('the stored style stays readable although nothing draws it', () async {
      await Hive.box<dynamic>('profile').put('corner_mascot_style', 'flat');
      expect(GretCornerRepository().style, MascotStyle.flat);
      await Hive.box<dynamic>('profile').put('corner_mascot_style', 'pixel');
      expect(GretCornerRepository().style, MascotStyle.soft);
    });

    testWidgets('Góc của Gret offers no drawing style and draws the new friends', (tester) async {
      await openMascots(tester);

      expect(find.byKey(const ValueKey('corner-style-flat')), findsNothing);
      expect(find.byKey(const ValueKey('friend-hermit')), findsOneWidget);
    });
  });

  group('Friends earned by studying', () {
    testWidgets('the Linh vật tab shows eight friends and their progress', (tester) async {
      await SessionRepository().save(
        Session(
          id: 's1',
          habitId: 'h1',
          start: now,
          plannedMinutes: 25,
          focusedSeconds: 3 * 3600 + 1800,
          distractionCount: 0,
        ),
      );
      await openMascots(tester);
      final list = find
          .descendant(
            of: find.byKey(const ValueKey('corner-mascot-list')),
            matching: find.byType(Scrollable),
          )
          .first;

      for (final text in [
        AppStrings.cornerOnTimeShort(0, 5),
        AppStrings.cornerReturnsShort(0, 5),
        '3,5/10 giờ',
        '3,5/30 giờ',
        AppStrings.cornerDaysProgress(0, 21),
        AppStrings.cornerDaysProgress(0, 66),
      ]) {
        await tester.scrollUntilVisible(find.textContaining(text), 100, scrollable: list);
        expect(find.textContaining(text), findsOneWidget, reason: text);
      }

      await tester.scrollUntilVisible(find.text('Mây'), -100, scrollable: list);
      await tapAndSettle(tester, find.text('Mây'));
      expect(find.text('Sứa'), findsOneWidget);
      expect(
        find.text('${AppStrings.cornerNeedHours(10)}\n${AppStrings.cornerSoFar('3,5/10 giờ')}'),
        findsOneWidget,
      );
    });
  });

  group("Gret's home (spec 021)", () {
    testWidgets("a decoration bought in Góc của Gret stands by Gret's house on Hôm nay", (
      tester,
    ) async {
      await SessionRepository().save(
        Session(
          id: 's1',
          habitId: 'h1',
          start: now,
          plannedMinutes: 25,
          focusedSeconds: 50 * 300,
          distractionCount: 0,
        ),
      );
      await pumpApp(tester, size: _phone, clock: () => now);
      await tapAndSettle(tester, find.byTooltip(AppStrings.cornerOpen));
      await tapAndSettle(tester, find.byKey(const ValueKey('corner-row-scene')));
      final list = find
          .descendant(
            of: find.byKey(const ValueKey('corner-sea-list')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(find.text('Đèn lồng sứa'), 150, scrollable: list);
      await tapAndSettle(tester, find.text('Đèn lồng sứa'));
      await tapAndSettle(tester, find.text(AppStrings.cornerObtain(40)));

      expect(GretCornerRepository().decor, {DecorSpot.leftBack: 'deco_jelly_lantern'});
      // Spec 027 D5: Hôm nay shows the night band; Gret's house and its decorations stand in the
      // living sea of a study session.
      await tapAndSettle(tester, find.byTooltip('Quay lại'));
      await tapAndSettle(tester, find.byTooltip('Quay lại'));
      // Let the "got it" snackbar go first: it would cover "Bỏ qua" on the next screen.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Study in Gret's sea, not the café the long session has unlocked.
      if (find.text(AppStrings.studyAt(AppStrings.nextPlaceCafe)).evaluate().isNotEmpty) {
        await tester.ensureVisible(find.byKey(const ValueKey('today-place-chip')));
        await tapAndSettle(tester, find.byKey(const ValueKey('today-place-chip')));
      }
      await holdToStart(tester);
      await tapAndSettle(tester, find.text('Vào học thôi'));
      expect(_svg('assets/scene/home_house.svg'), findsOneWidget);
      expect(_svg('assets/scene/deco_jelly_lantern.svg'), findsOneWidget);
    });
  });

  group('Emotes', () {
    test('a habit crossing 7, 21, 40 or 66 done days is a milestone', () {
      expect(GretEmotes.reachedMilestone({'h1': 6}, {'h1': 7}), isTrue);
      expect(GretEmotes.reachedMilestone({'h1': 20}, {'h1': 21, 'h2': 3}), isTrue);
      expect(GretEmotes.reachedMilestone({'h1': 7}, {'h1': 8}), isFalse);
      expect(GretEmotes.reachedMilestone({'h1': 8}, {'h1': 7}), isFalse, reason: 'unticked');
      expect(GretEmotes.reachedMilestone(const {}, {'h1': 1}), isFalse);
    });

    testWidgets('tapping Gret on Hôm nay shows love, every third tap a wink', (tester) async {
      await pumpApp(tester, size: _phone, clock: () => now);
      // Love and wink share one drawing, so the emote is read from its provider.
      MascotMood? mood() =>
          ProviderScope.containerOf(tester.element(find.byType(GretView))).read(gretEmoteProvider);
      final before = mood();

      await tester.tap(find.byType(GretView));
      await tester.pump();
      expect(mood(), MascotMood.love);
      await tester.tap(find.byType(GretView));
      await tester.pump();
      expect(mood(), MascotMood.love);
      await tester.tap(find.byType(GretView));
      await tester.pump();
      expect(mood(), MascotMood.wink);

      await tester.pump(AppMotion.emote + const Duration(milliseconds: 100));
      await tester.pump(AppMotion.speechBubble);
      expect(mood(), before);
    });

    testWidgets('Hôm nay opened in the morning winks once, as the launch screen goes', (
      tester,
    ) async {
      now = DateTime(2026, 11, 27, 8);
      await pumpApp(tester, size: _phone, clock: () => now, launchScreen: true);
      await tester.pump();
      // The launch screen draws its own Gret on top; read the one on Hôm nay.
      final gret = find.descendant(of: find.byType(TodayScreen), matching: find.byType(GretView));
      MascotMood? emote() =>
          ProviderScope.containerOf(tester.element(gret)).read(gretEmoteProvider);
      // Not behind the launch screen, where nobody sees it (found in review, 2026-12-06).
      expect(emote(), isNull);

      await tester.pump(AppLaunch.handoff + AppMotion.launch);
      await tester.pump();
      expect(find.byKey(LaunchOverlay.sceneKey), findsNothing);
      expect(emote(), MascotMood.wink);

      await tester.pump(AppMotion.emote + const Duration(milliseconds: 100));
      expect(emote(), isNot(MascotMood.wink));
    });

    test('an emote clears itself', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(gretEmoteProvider.notifier).show(MascotMood.proud);
      expect(container.read(gretEmoteProvider), MascotMood.proud);
      await Future<void>.delayed(AppMotion.emote + const Duration(milliseconds: 50));
      expect(container.read(gretEmoteProvider), isNull);
    });
  });
}
