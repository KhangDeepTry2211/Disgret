// 5.3 Hôm nay (spec 010; spec 027 D5): the night band with Gret on top, the rounded sheet over it,
// and the tab bar floats on every tab.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/habit_log.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/widgets/empty_goal_view.dart';
import 'package:focus_app/widgets/hold_to_start_button.dart';
import 'package:focus_app/widgets/mascot/mascot_bubbles.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/ripple_add_button.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Goal _goal = Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai');
const Size _phone = Size(412, 915);

/// A point on the sheet that is on screen: just below the top of Hôm nay's list.
Offset _listPoint(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('today-sheet'))).topCenter + const Offset(0, 40);

void main() {
  late DateTime now;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime.now();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });

  tearDown(() async => Hive.close());

  Future<void> withPlan() async {
    await GoalRepository().save(_goal);
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  }

  Future<void> openApp(WidgetTester tester, {Size size = _phone}) =>
      pumpApp(tester, size: size, clock: () => now);

  Rect rectOf(WidgetTester tester, Finder finder) => tester.getRect(finder.first);

  group('The night band on Hôm nay (spec 027 D5)', () {
    testWidgets('the band is on top, the sheet overlaps it, and both scroll with the page', (
      tester,
    ) async {
      await withPlan();
      // More habits and a small phone, so the page is taller than the screen and scrolls.
      for (var i = 2; i <= 5; i++) {
        await HabitRepository().save(
          Habit(
            id: 'h$i',
            goalId: 'g1',
            name: 'Thói quen $i',
            minMinutesPerDay: 15,
            startDate: now,
          ),
        );
      }
      await openApp(tester, size: smallPhone);
      final band = rectOf(tester, find.byType(SeaBand));
      final sheet = rectOf(tester, find.byKey(const ValueKey('today-sheet')));
      expect(band.width, smallPhone.width);
      expect(sheet.top, lessThan(band.bottom), reason: 'The rounded sheet overlaps the waves');

      await tester.dragFrom(_listPoint(tester), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(rectOf(tester, find.byType(SeaBand)).top, lessThan(band.top - 50));
    });

    testWidgets('Gret sits in the upper part and the cards start below the band', (tester) async {
      await withPlan();
      await openApp(tester);

      final gret = rectOf(tester, find.byType(GretView));
      expect(gret.center.dy, lessThan(_phone.height * 0.4));
      expect(
        rectOf(tester, find.byKey(const ValueKey('today-progress-card'))).top,
        greaterThan(gret.bottom),
      );
    });

    testWidgets('tapping Gret makes Gret talk', (tester) async {
      await withPlan();
      await openApp(tester);

      await tester.tapAt(tester.getCenter(find.byType(GretView)));
      await tester.pump();

      expect(find.byType(SpeechBubble), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('with no goal yet, the invitation sits on a glass card under the band', (
      tester,
    ) async {
      await openApp(tester);

      expect(find.byType(SeaBand), findsOneWidget);
      final card = find.ancestor(
        of: find.byType(EmptyGoalView),
        matching: find.byKey(const ValueKey('today-empty-card')),
      );
      expect(card, findsOneWidget);
    });
  });

  group('Floating tab bar (US2, FR-003)', () {
    testWidgets('the tab bar is inset from the edges', (tester) async {
      await withPlan();
      await openApp(tester);

      final bar = rectOf(tester, find.byType(NavigationBar));
      expect(bar.left, greaterThanOrEqualTo(16));
      expect(bar.right, lessThanOrEqualTo(_phone.width - 16));
      expect(bar.bottom, lessThanOrEqualTo(_phone.height - 16));
    });

    testWidgets('"Bắt đầu" is in the bar; the Thói quen "+" stays above it', (tester) async {
      await withPlan();
      await openApp(tester);
      final bar = rectOf(tester, find.byType(NavigationBar));

      // Since 2026-12-05 the hold control is the round button in the middle of the bar.
      final hold = rectOf(tester, find.byType(HoldToStartButton));
      expect(bar.inflate(1).contains(hold.center), isTrue);

      await tapAndSettle(tester, find.widgetWithText(NavigationDestination, AppStrings.tabHabits));
      expect(rectOf(tester, find.byType(RippleAddButton)).bottom, lessThanOrEqualTo(bar.top));
    });

    // Spec 025: the selected tab sits in a navy pill that glides to the tab chosen.
    testWidgets('the navy pill sits under the selected tab', (tester) async {
      await withPlan();
      await openApp(tester);
      Rect pill() => rectOf(tester, find.byKey(const ValueKey('tab-pill')));
      Rect tab(String label) => rectOf(tester, find.widgetWithText(NavigationDestination, label));

      expect(pill().center.dx, closeTo(tab(AppStrings.tabToday).center.dx, 2));

      await tapAndSettle(
        tester,
        find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
      );
      expect(pill().center.dx, closeTo(tab(AppStrings.tabProgress).center.dx, 2));
    });

    // Lead's request (2026-11-29): the tab bar shows icons only, and Thói quen and Tiến độ use
    // the navy bar that Hôm nay's header collapses into.
    testWidgets('icons only in the tab bar; the glass bar on Thói quen and Tiến độ', (
      tester,
    ) async {
      await withPlan();
      await openApp(tester);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      final context = tester.element(find.byType(NavigationBar));
      expect(
        bar.labelBehavior ?? NavigationBarTheme.of(context).labelBehavior,
        NavigationDestinationLabelBehavior.alwaysHide,
      );

      await tapAndSettle(tester, find.widgetWithText(NavigationDestination, AppStrings.tabHabits));
      // Spec 027: Thói quen has the clear glass bar of the Habits board.
      expect(find.byType(GlassAppBar), findsOneWidget);
      await tapAndSettle(
        tester,
        find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
      );
      expect(find.byType(GlassAppBar), findsOneWidget);
    });

    testWidgets('a small phone shows Hôm nay and Thói quen without overflow', (tester) async {
      await withPlan();
      await openApp(tester, size: smallPhone);
      expect(tester.takeException(), isNull);

      await tapAndSettle(tester, find.widgetWithText(NavigationDestination, AppStrings.tabHabits));
      expect(tester.takeException(), isNull);
    });
    testWidgets('the end of Tiến độ scrolls above the bar', (tester) async {
      await withPlan();
      await HabitLogRepository().save(
        HabitLog(id: 'l1', habitId: 'h1', date: now, source: HabitLogSource.manual, minutes: 30),
      );
      await openApp(tester);
      await tapAndSettle(
        tester,
        find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
      );

      await tester.drag(find.byType(ListView).last, const Offset(0, -5000));
      await tester.pumpAndSettle();

      final bar = rectOf(tester, find.byType(NavigationBar));
      final footnote = find.textContaining('Ngày hoàn hảo: mọi thói quen');
      expect(rectOf(tester, footnote).bottom, lessThanOrEqualTo(bar.top));
    });
  });
}
