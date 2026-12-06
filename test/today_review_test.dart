// Hôm nay after the lead's UI/UX review (2026-12-05, the ui-ux-pro-max pre-delivery checklist):
// text on the light blue card reaches 4.5:1, habit rows read as one button, a screen reader can use
// every control, Góc của Gret is a 48 dp target that reads the pearls, the plan and the place have
// different icons, and Gret's line keeps the student's text size on large system text without
// covering the header or Gret. The ring's track reaches 3:1 too, with a gap to its done arc.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/mascot/mascot_bubbles.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Goal _goal = Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai');

const Size _phone = Size(412, 915);

/// WCAG contrast of two opaque colours.
double _contrast(Color a, Color b) {
  final high = math.max(a.computeLuminance(), b.computeLuminance());
  final low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  late DateTime now;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 10);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(_goal);
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  });

  tearDown(() async {
    await Hive.close();
  });

  Future<void> openApp(WidgetTester tester) => pumpApp(tester, size: _phone, clock: () => now);

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    test('$name: text on the blue card and in its habit rows reads at 4.5:1', () {
      final card = Color.alphaBlend(
        theme.extension<AppTokens>()!.blueCard,
        theme.colorScheme.surface,
      );
      final row = Color.alphaBlend(AppToday.rowInCard, card);
      for (final (what, text, under) in [
        ('title', AppColors.onNavy, card),
        ('goal', AppToday.cardCaption, card),
        ('next minutes', AppToday.nextText, card),
        ('habit name', AppColors.onNavy, row),
        ('habit time', AppToday.cardCaption, row),
        ('next habit minutes', AppToday.nextText, row),
      ]) {
        expect(
          _contrast(Color.alphaBlend(text, under), under),
          greaterThanOrEqualTo(4.5),
          reason: what,
        );
      }
    });
  }

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    test("$name: the ring's track and its done arc stand out from the blue card at 3:1", () {
      final card = Color.alphaBlend(
        theme.extension<AppTokens>()!.blueCard,
        theme.colorScheme.surface,
      );
      expect(
        _contrast(Color.alphaBlend(AppToday.ringTrack, card), card),
        greaterThanOrEqualTo(3),
        reason: 'track',
      );
      expect(_contrast(AppToday.segmentDone, card), greaterThanOrEqualTo(3), reason: 'done arc');
    });
  }

  testWidgets('a gap keeps the done arc off the track, which is almost as light', (tester) async {
    await openApp(tester);

    final ring = tester.widget<CircularProgressIndicator>(
      find.descendant(
        of: find.byKey(const ValueKey('today-progress-card')),
        matching: find.byType(CircularProgressIndicator),
      ),
    );
    expect(ring.backgroundColor, AppToday.ringTrack);
    expect(ring.color, AppToday.segmentDone);
    expect(ring.trackGap, AppToday.ringGap);
    expect(AppToday.ringGap, greaterThan(0));
    // The gap is drawn only by the 2024 ring (the goldens show no habit done, so no gap).
    // ignore: deprecated_member_use
    expect(ring.year2023, isFalse);
    // As big as before: no padding and the stroke on the circle, as the 2023 ring drew it.
    expect(ring.padding, EdgeInsets.zero);
    expect(ring.strokeAlign, CircularProgressIndicator.strokeAlignCenter);
  });

  testWidgets('a habit row reads as one button that opens the habit', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    final row = find.bySemanticsLabel(
      AppStrings.taskRowSemantics(
        name: 'Ôn Toán',
        planned: 30,
        time: AppStrings.ticketAnyTime,
        done: false,
        next: true,
      ),
    );
    expect(row, findsOneWidget);
    expect(tester.getSemantics(row), isSemantics(isButton: true, hasTapAction: true));
    semantics.dispose();
  });

  testWidgets('Góc của Gret is a 48 dp target and reads the pearls', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    final corner = find.byTooltip(AppStrings.cornerOpen);
    expect(tester.getSize(corner).shortestSide, greaterThanOrEqualTo(AppToday.cornerButton));
    expect(AppToday.cornerButton, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(corner),
      isSemantics(isButton: true, hasTapAction: true, value: AppStrings.cornerPearls(0)),
    );
    // The number on the badge is not read again on its own.
    expect(find.bySemanticsLabel(RegExp(r'^0$')), findsNothing);
    semantics.dispose();
  });

  testWidgets('the plan button and the place row have different icons', (tester) async {
    await openApp(tester);

    final card = find.byKey(const ValueKey('today-progress-card'));
    final place = find.byKey(const ValueKey('today-place-chip'));
    expect(find.descendant(of: card, matching: find.byIcon(AppIcons.tune)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byIcon(AppIcons.swapPlan)), findsNothing);
    expect(find.descendant(of: place, matching: find.byIcon(AppIcons.swapPlan)), findsOneWidget);
  });

  testWidgets('a screen reader can open Tiến độ from the header and switch the place', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    for (final label in [AppStrings.placeSwitchHint, 'Chạm để mở Tiến độ']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp(RegExp.escape(label)))),
        isSemantics(isButton: true, hasTapAction: true),
        reason: label,
      );
    }
    semantics.dispose();
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets("system text ×$scale: Gret's line keeps its size between the header and Gret", (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openApp(tester);

      final line = find.byKey(const ValueKey('today-gret-bubble'));
      // Not shrunk to fit: the box around the bubble is as tall as the bubble itself.
      expect(
        tester.getSize(line).height,
        moreOrLessEquals(tester.getSize(find.byType(SpeechBubble)).height, epsilon: 0.5),
      );
      final rect = tester.getRect(line);
      expect(rect.overlaps(tester.getRect(find.byType(GretView))), isFalse);
      for (final above in [
        find.byKey(const ValueKey('today-stats')),
        find.byTooltip(AppStrings.cornerOpen),
      ]) {
        expect(rect.top, greaterThanOrEqualTo(tester.getRect(above).bottom));
      }
    });
  }
}
