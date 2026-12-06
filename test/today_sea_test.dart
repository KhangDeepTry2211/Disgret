// 5.3 Hôm nay (spec 003 US1, FR-009, FR-010; spec 027 D5–D7: the night band with the round Gret,
// three stat cards; spec 001 SC-002 still holds).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/event_repository.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/sea_providers.dart';
import 'package:focus_app/screens/today_screen.dart';
import 'package:focus_app/widgets/hold_to_start_button.dart';
import 'package:focus_app/widgets/mascot/mascot_bubbles.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Goal _goal = Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai');

const Size _phone = Size(412, 915);

void main() {
  late DateTime now;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    // Mid-morning: late at night Gret sleeps (spec 021), which would make these checks depend on
    // the hour the tests run.
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 10);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(_goal);
    // Created today, so a brand-new user: no missed days yet.
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  });

  tearDown(() async {
    await Hive.close();
  });

  Future<void> openApp(WidgetTester tester) => pumpApp(tester, size: _phone, clock: () => now);

  testWidgets('shows the band with Gret, the streak, focus and distraction cards for a new user', (
    tester,
  ) async {
    await openApp(tester);

    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.byType(SeaBand), findsOneWidget);
    expect(find.byType(GretView), findsOneWidget);
    // Since 2026-12-05 the numbers are one line under the greeting, read as one button.
    expect(find.byKey(const ValueKey('today-stats')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(RegExp.escape('Chuỗi 0 ngày học liên tiếp'))),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(
          RegExp.escape(AppStrings.statSemantics(AppStrings.statFocus, 0, AppStrings.unitMinutes)),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(
          RegExp.escape(AppStrings.statSemantics(AppStrings.statAway, 0, AppStrings.unitTimes)),
        ),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('Gret đang vui')), findsOneWidget);
  });

  testWidgets('still exactly one control leads into a session (spec 001 SC-002)', (tester) async {
    await openApp(tester);

    expect(find.byType(HoldToStartButton), findsOneWidget);
    expect(find.text(AppStrings.start), findsOneWidget);
    // Since 2026-12-05: in the middle of the floating tab bar.
    expect(
      find.descendant(of: find.byType(FloatingNavBar), matching: find.byType(HoldToStartButton)),
      findsOneWidget,
    );
  });

  testWidgets('tapping Gret shows a line and starts nothing', (tester) async {
    await openApp(tester);

    await tester.tap(find.byType(GretView));
    await tester.pump();

    expect(find.byType(TodayScreen), findsOneWidget);
    final happyLines = find.byWidgetPredicate(
      (widget) => widget is Text && AppStrings.gretHappy.contains(widget.data),
    );
    expect(happyLines, findsOneWidget);

    // The line disappears after a few seconds.
    await tester.pump(const Duration(seconds: 4));
    expect(happyLines, findsNothing);
  });

  testWidgets('the band fills the top; what Gret says never covers the header buttons', (
    tester,
  ) async {
    await openApp(tester);

    final band = tester.getRect(find.byType(SeaBand));
    expect(band.width, _phone.width);
    final corner = find.byTooltip(AppStrings.cornerOpen);
    expect(find.descendant(of: find.byType(SeaBand), matching: corner), findsOneWidget);

    await tester.tap(find.byType(GretView));
    await tester.pump();
    final bubble = tester.getRect(find.byType(SpeechBubble));
    expect(bubble.overlaps(tester.getRect(corner)), isFalse);
    expect(bubble.overlaps(tester.getRect(find.byType(GretView))), isFalse);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a distraction today lowers the clarity by 5 points', (tester) async {
    await EventRepository().logSessionDistracted(awaySeconds: 30, distractionIndex: 1);
    await openApp(tester);

    // Spec 027 D7: the clarity number moved from Hôm nay to Tiến độ; the sea state still drops.
    final container = ProviderScope.containerOf(tester.element(find.byType(TodayScreen)));
    expect(container.read(seaStateProvider).clarity, 65);
  });
}
