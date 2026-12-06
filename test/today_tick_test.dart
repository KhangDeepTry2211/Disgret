// Hôm nay, the round tick at the end of a habit row (lead's choice after the UI/UX review,
// 2026-12-05: "Cho tick thật"). It marks the habit done for today like the Thói quen tab does,
// offers "Hoàn tác", unticks a habit ticked by hand and stays on for a habit done by Focus minutes.
// Tapping the rest of the row still opens the habit.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/habit_progress.dart';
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
import 'package:focus_app/screens/habit_detail_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Goal _goal = Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai');

const Size _phone = Size(412, 915);

final Finder _tick = find.byKey(const ValueKey('today-tick-h1'));

void main() {
  late DateTime now;
  late Habit habit;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 10);
    habit = Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(_goal);
    await HabitRepository().save(habit);
  });

  tearDown(() async {
    await Hive.close();
  });

  Future<void> openApp(WidgetTester tester) => pumpApp(tester, size: _phone, clock: () => now);

  bool doneToday() => HabitProgress.isDone(habit, now, HabitLogRepository().getAll());

  List<HabitLogSource> marksToday() => [
    for (final log in HabitLogRepository().getAll())
      if (log.source.isDayMark) log.source,
  ];

  String rowLabel({required bool done, required bool next}) => AppStrings.taskRowSemantics(
    name: 'Ôn Toán',
    planned: 30,
    time: AppStrings.ticketAnyTime,
    done: done,
    next: next,
  );

  testWidgets('the tick is a 48 dp checkbox a screen reader can use', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    expect(tester.getSize(_tick).shortestSide, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(_tick),
      isSemantics(
        label: AppStrings.taskTick('Ôn Toán'),
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('tapping the tick marks the habit done for today without opening it', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    await tester.tap(_tick);
    await tester.pumpAndSettle();

    expect(doneToday(), isTrue);
    expect(marksToday(), [HabitLogSource.manual]);
    expect(find.byType(HabitDetailScreen), findsNothing);
    expect(find.text(AppStrings.taskTicked('Ôn Toán')), findsOneWidget);
    expect(find.bySemanticsLabel(rowLabel(done: true, next: false)), findsOneWidget);
    expect(tester.getSemantics(_tick), isSemantics(hasCheckedState: true, isChecked: true));
    semantics.dispose();
  });

  testWidgets('Hoàn tác takes the tick back and keeps what the day had before', (tester) async {
    await HabitLogRepository().setMark(habit, now, HabitLogSource.skip);
    await openApp(tester);

    await tester.tap(_tick);
    await tester.pumpAndSettle();
    expect(marksToday(), [HabitLogSource.manual]);

    await tester.tap(find.text(AppStrings.undo));
    await tester.pumpAndSettle();
    expect(marksToday(), [HabitLogSource.skip]);
    expect(doneToday(), isFalse);
  });

  testWidgets('tapping the tick of a habit ticked by hand unticks it', (tester) async {
    await HabitLogRepository().markDone(habit, now);
    await openApp(tester);

    await tester.tap(_tick);
    await tester.pumpAndSettle();

    expect(doneToday(), isFalse);
    expect(marksToday(), isEmpty);
    expect(find.text(AppStrings.taskTicked('Ôn Toán')), findsNothing);
  });

  testWidgets('a habit done by Focus minutes keeps its tick: unticking cannot erase them', (
    tester,
  ) async {
    await HabitLogRepository().save(
      HabitLog(id: 'focus_1', habitId: 'h1', date: now, source: HabitLogSource.focus, minutes: 30),
    );
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    expect(
      tester.getSemantics(_tick),
      isSemantics(
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: false,
        hint: AppStrings.tickFromFocus,
      ),
    );
    await tester.tap(_tick, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(doneToday(), isTrue);
    expect(HabitLogRepository().getById('focus_1'), isNotNull);
    semantics.dispose();
  });

  testWidgets('tapping the rest of the row still opens the habit', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    await tester.tap(find.bySemanticsLabel(rowLabel(done: false, next: true)));
    await tester.pumpAndSettle();

    expect(find.byType(HabitDetailScreen), findsOneWidget);
    expect(doneToday(), isFalse);
    semantics.dispose();
  });
}
