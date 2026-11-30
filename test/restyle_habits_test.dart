// 4.1, 4.2 Thói quen and the habit form in the new look (spec 027 group 4), light and dark: the
// glass bar, pill tabs and glass filter chips; habit cards with the 14-week heat map, streak and
// rate (D2, D12); the empty states; the form with pill segments and the gradient save button.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/screens/habit_form_screen.dart';
import 'package:focus_app/screens/habits_screen.dart';
import 'package:focus_app/widgets/habit_heat_map.dart';
import 'package:focus_app/widgets/habit_today_card.dart';
import 'package:focus_app/widgets/ripple_add_button.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(390, 844);

void main() {
  final now = DateTime(2026, 11, 30, 10);

  setUp(() async {
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });
  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      Future<void> openHabits(WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _phone, clock: () => now);
        await tapAndSettle(
          tester,
          find.widgetWithText(NavigationDestination, AppStrings.tabHabits),
        );
      }

      testWidgets('habits: glass bar, pill tabs, glass chips, cards with the 14-week map', (
        tester,
      ) async {
        await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
        await HabitRepository().save(
          Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
        );
        await openHabits(tester);

        final screen = find.byType(HabitsScreen);
        expect(find.descendant(of: screen, matching: find.byType(GlassAppBar)), findsOneWidget);
        expect(find.byType(PillSegments<Object>), findsNothing);
        expect(find.text(AppStrings.habitsByDay), findsOneWidget);
        expect(find.text('Tuần'), findsOneWidget);
        expect(find.text('Tổng thể'), findsOneWidget);
        expect(find.widgetWithText(ChoiceChip, 'Sáng'), findsOneWidget);

        final card = find.byType(HabitTodayCard);
        expect(find.descendant(of: card, matching: find.byType(GlassCard)), findsOneWidget);
        final map = tester.widget<HabitHeatCalendar>(
          find.descendant(of: card, matching: find.byType(HabitHeatCalendar)),
        );
        expect(map.weeks, 14);
        expect(find.descendant(of: card, matching: find.text(AppStrings.habitStreak(0))), findsOne);
        expect(
          find.descendant(of: card, matching: find.textContaining('14 tuần gần nhất')),
          findsOneWidget,
        );
        // D10: the floating "+" stays.
        expect(find.byType(RippleAddButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('habits, empty: one call to create the first habit', (tester) async {
        await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
        await openHabits(tester);

        expect(find.text('Chưa có thói quen nào'), findsOneWidget);
        expect(find.widgetWithText(GradientPillButton, 'Tạo thói quen đầu tiên'), findsOneWidget);
      });

      testWidgets('the form: glass close button, pill segments, gradient save button', (
        tester,
      ) async {
        await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
        await openHabits(tester);
        await tapAndSettle(
          tester,
          find.widgetWithText(GradientPillButton, 'Tạo thói quen đầu tiên'),
        );

        final form = find.byType(HabitFormScreen);
        expect(form, findsOneWidget);
        expect(find.byTooltip(AppStrings.close), findsOneWidget);
        expect(find.descendant(of: form, matching: find.byType(SkyBackdrop)), findsOneWidget);
        expect(find.text('Việc một lần'), findsOneWidget);
        expect(find.text('Hằng tuần'), findsOneWidget);
        expect(find.widgetWithText(GradientPillButton, 'Lưu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
