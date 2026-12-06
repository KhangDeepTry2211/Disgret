// 2.1 Hôm nay (spec 018): hold the round button 1.5 s to start studying.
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
import 'package:focus_app/widgets/hold_to_start_button.dart';
import 'package:focus_app/widgets/ui/floating_nav_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

void main() {
  final hold = find.byType(HoldToStartButton);

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() async {
    await openMemoryBoxes();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
    await HabitRepository().save(
      Habit(
        id: 'h1',
        goalId: 'g1',
        name: 'Ôn Toán',
        minMinutesPerDay: 15,
        startDate: DateTime(2026),
      ),
    );
  });
  tearDown(() async => Hive.close());

  testWidgets('the round button sits in the middle of the tab bar (2026-12-05)', (tester) async {
    await pumpApp(tester);

    expect(find.descendant(of: find.byType(FloatingNavBar), matching: hold), findsOneWidget);
    expect(tester.widget<HoldToStartButton>(hold).round, isTrue);
    expect(tester.getSemantics(hold).label, contains(AppStrings.holdReady));
    expect(find.text(AppStrings.start), findsOneWidget);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(tester.getCenter(hold).dx, closeTo(bar.center.dx, 1));
    expect(tester.getSize(hold).height, AppHold.barButton);
  });

  testWidgets('the round button is bigger than the bar and rises above it (lead, 2026-12-05)', (
    tester,
  ) async {
    await pumpApp(tester);

    final bar = tester.getRect(find.byType(NavigationBar));
    final button = tester.getRect(hold);
    expect(button.height, greaterThanOrEqualTo(bar.height + 16));
    expect(button.top, lessThan(bar.top));
    expect(button.bottom, lessThanOrEqualTo(bar.bottom));
  });

  testWidgets('holding the part above the bar starts too', (tester) async {
    await pumpApp(tester);

    final bar = tester.getRect(find.byType(NavigationBar));
    final button = tester.getRect(hold);
    final gesture = await tester.startGesture(Offset(button.center.dx, (button.top + bar.top) / 2));
    await tester.pump();
    await tester.pump(AppMotion.holdToStart + const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(hold, findsNothing, reason: 'Left Hôm nay for the study flow');
  });

  testWidgets('a quick tap only asks to hold longer', (tester) async {
    await pumpApp(tester);
    await showStartControl(tester);

    await tester.tap(hold);
    await tester.pump();

    expect(find.text(AppStrings.holdLonger), findsOneWidget);
    expect(hold, findsOneWidget, reason: 'Still on Hôm nay');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('letting go early drains the ring and starts nothing', (tester) async {
    await pumpApp(tester);
    await showStartControl(tester);

    final gesture = await tester.startGesture(tester.getCenter(hold));
    await tester.pump();
    await tester.pump(AppMotion.holdToStart ~/ 2);
    await gesture.up();
    await tester.pumpAndSettle();

    // Still on Hôm nay: nothing started.
    expect(hold, findsOneWidget);
    expect(find.byKey(const ValueKey('today-progress-card')), findsOneWidget);
  });

  testWidgets('holding 1.5 s opens the study flow', (tester) async {
    await pumpApp(tester);

    await holdToStart(tester);

    expect(hold, findsNothing, reason: 'Left Hôm nay for the study flow');
  });

  testWidgets('a screen reader starts it with a double-tap', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);

    tester.semantics.tap(find.semantics.byLabel(RegExp('^${AppStrings.holdReady}')));
    await tester.pumpAndSettle();

    expect(hold, findsNothing);
    semantics.dispose();
  });
}
