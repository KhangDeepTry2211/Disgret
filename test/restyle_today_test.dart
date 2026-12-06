// 5.1 Hôm nay in the new look (spec 027 group 2), light and dark: with a plan, with no goal and
// with a goal but no habit; and today's stats count only today's sessions.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/widgets/empty_goal_view.dart';
import 'package:focus_app/widgets/hold_to_start_button.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(390, 844);

void main() {
  final now = DateTime(2026, 11, 29, 10);

  setUp(() async {
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });
  tearDown(() async => Hive.close());

  Future<void> withPlan() async {
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  }

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      Future<void> open(WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _phone, clock: () => now);
      }

      testWidgets('with a plan: band, week, stats, blue card with the hold control, tasks', (
        tester,
      ) async {
        await withPlan();
        await open(tester);

        expect(Theme.of(tester.element(find.byType(SeaBand))).brightness, brightness);
        expect(find.byType(SeaBand), findsOneWidget);
        // The week strip was removed (lead's request, 2026-12-05).
        expect(find.text(AppStrings.weekTitle), findsNothing);
        // The three stat cards became one line in the header (2026-12-05).
        expect(find.byKey(const ValueKey('today-stat-streak')), findsOneWidget);
        expect(find.byKey(const ValueKey('today-stat-focus')), findsOneWidget);
        expect(find.byKey(const ValueKey('today-stat-away')), findsOneWidget);
        final card = find.byKey(const ValueKey('today-progress-card'));
        expect(tester.widget<GlassCard>(card).onBlue, isTrue);
        // The hold control moved from the card to the middle of the tab bar (2026-12-05).
        expect(find.descendant(of: card, matching: find.byType(HoldToStartButton)), findsNothing);
        expect(
          find.descendant(
            of: find.byType(FloatingNavBar),
            matching: find.byType(HoldToStartButton),
          ),
          findsOneWidget,
        );
        expect(find.descendant(of: card, matching: find.text('Đỗ đại học')), findsOneWidget);
        expect(find.descendant(of: card, matching: find.text('Ôn Toán')), findsOneWidget);
        expect(find.descendant(of: card, matching: find.text('0/1')), findsOneWidget);
        // Today's habits are rows inside the same card, the next one tagged "Tiếp theo".
        expect(find.descendant(of: card, matching: find.text('30 phút')), findsOneWidget);
        expect(find.descendant(of: card, matching: find.text(AppStrings.nextTag)), findsOneWidget);
        // Gret says what comes next and points at the hold button.
        expect(find.text(AppStrings.gretNextLine('Ôn Toán', 30)), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('no goal yet: the invitation on a glass card, no hold control', (tester) async {
        await open(tester);

        expect(find.byType(EmptyGoalView), findsOneWidget);
        expect(find.byKey(const ValueKey('today-empty-card')), findsOneWidget);
        expect(find.byType(HoldToStartButton), findsNothing);
        // Nothing to start yet: the bar has no empty middle slot (2026-12-05).
        expect(find.byKey(const ValueKey('nav-centre-slot')), findsNothing);
      });

      testWidgets('a goal without habits: one call to add a habit', (tester) async {
        await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
        await open(tester);

        expect(find.text(AppStrings.noHabitTitle), findsOneWidget);
        expect(find.widgetWithText(GradientPillButton, AppStrings.addHabit), findsOneWidget);
        expect(find.byType(HoldToStartButton), findsNothing);
      });
    });
  }

  testWidgets("the focus and distraction cards count today's sessions only", (tester) async {
    await withPlan();
    for (final (id, start, seconds, away) in [
      ('s1', DateTime(2026, 11, 29, 7), 25 * 60, 1),
      ('s2', DateTime(2026, 11, 29, 9), 20 * 60, 2),
      ('s3', DateTime(2026, 11, 28, 21), 50 * 60, 5),
    ]) {
      await SessionRepository().save(
        Session(
          id: id,
          habitId: 'h1',
          start: start,
          plannedMinutes: 25,
          focusedSeconds: seconds,
          distractionCount: away,
        ),
      );
    }
    await pumpApp(tester, size: _phone, clock: () => now);

    expect(
      find.bySemanticsLabel(
        RegExp(
          RegExp.escape(AppStrings.statSemantics(AppStrings.statFocus, 45, AppStrings.unitMinutes)),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(
          RegExp.escape(AppStrings.statSemantics(AppStrings.statAway, 3, AppStrings.unitTimes)),
        ),
      ),
      findsOneWidget,
    );
  });
}
