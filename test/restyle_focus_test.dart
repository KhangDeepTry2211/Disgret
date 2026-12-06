// 3.1, 3.4 Focus in the new look (spec 027 group 3), light and dark: the plan sheet with pill
// segments (FocusSetup board), the running session in glass (FocusRun board, D9: the sea stays in
// a rounded card) and the summary with the round Gret (FocusDone board).
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/screens/focus_screen.dart';
import 'package:focus_app/screens/summary_screen.dart';
import 'package:focus_app/widgets/cafe/cafe_session_view.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/sea/sea_scene.dart';
import 'package:focus_app/widgets/session_plan_sheet.dart';
import 'package:focus_app/widgets/streak_card.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Size _phone = Size(390, 844);

void main() {
  late DateTime now;

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime(2026, 11, 30, 10);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 25, startDate: now),
    );
  });
  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      Future<void> open(WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _phone, clock: () => now);
      }

      testWidgets('the plan sheet: a ring with the length, pill segments, the gradient button', (
        tester,
      ) async {
        await open(tester);
        await tapAndSettle(tester, find.byTooltip(AppStrings.changePlan));

        final sheet = find.byType(SessionPlanSheet);
        expect(find.descendant(of: sheet, matching: find.text('25:00')), findsOneWidget);
        expect(find.descendant(of: sheet, matching: find.byType(PillSegments<int?>)), findsOne);
        expect(
          find.descendant(of: sheet, matching: find.byType(PillSegments<Object>)),
          findsNothing,
        );
        expect(find.descendant(of: sheet, matching: find.byType(GradientPillButton)), findsOne);

        // Picking 45 updates the ring before applying.
        await tapAndSettle(tester, find.text('45 phút'));
        expect(find.descendant(of: sheet, matching: find.text('45:00')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a running session: sea card, two glass stat cards, glass finish button', (
        tester,
      ) async {
        await open(tester);
        await holdToStart(tester);
        await tapAndSettle(tester, find.text('Vào học thôi'));

        final focus = find.byType(FocusScreen);
        expect(find.descendant(of: focus, matching: find.byType(SkyBackdrop)), findsOneWidget);
        // D9: the sea, or the café (the default place), stays in a rounded card.
        final scenes =
            find.descendant(of: focus, matching: find.byType(SeaScene)).evaluate().length +
            find.descendant(of: focus, matching: find.byType(CafeSessionView)).evaluate().length;
        expect(scenes, 1);
        expect(find.descendant(of: focus, matching: find.byType(GlassCard)), findsNWidgets(2));
        expect(find.widgetWithText(GlassPillButton, AppStrings.finishEarly), findsOneWidget);
        expect(find.byTooltip(AppStrings.back), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the summary: the round Gret, big minutes, glass cards, no second session', (
        tester,
      ) async {
        await open(tester);
        await holdToStart(tester);
        await tapAndSettle(tester, find.text('Vào học thôi'));
        now = now.add(const Duration(minutes: 25));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        final summary = find.byType(SummaryScreen);
        expect(summary, findsOneWidget);
        expect(find.descendant(of: summary, matching: find.byType(GretView)), findsOneWidget);
        expect(find.descendant(of: summary, matching: find.text('25')), findsWidgets);
        expect(find.byType(StreakCard), findsOneWidget);
        // The streak tile reads like its neighbours (lead's review, 2026-12-06): a big number with
        // a small unit, then a capitalised label.
        final streak = find.byType(StreakCard);
        expect(
          find.descendant(of: streak, matching: find.text(AppStrings.unitDays)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: streak, matching: find.text(AppStrings.streakTitle)),
          findsOneWidget,
        );
        expect(find.widgetWithText(GlassPillButton, AppStrings.backToToday), findsOneWidget);
        expect(find.widgetWithText(GradientPillButton, AppStrings.save), findsOneWidget);
        // ADR-0002: the summary offers no second way into a session.
        expect(find.textContaining('Làm thêm'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
