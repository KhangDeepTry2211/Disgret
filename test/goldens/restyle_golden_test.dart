// 5.x Restyled screens (spec 027): screenshots in light and dark to compare with the boards in
// design/redesign-2026-11/screens/. Windows only, like design_system_golden_test.dart.
// Regenerate after an intended visual change: flutter test test/goldens --update-goldens
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/data/mock_data.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/achievements_screen.dart';
import 'package:focus_app/screens/summary_screen.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/launch_overlay.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';

const Size _board = Size(390, 844);

/// Pumps [home] on a 390 × 844 phone with animations removed, so every frame is the end state.
Future<void> pumpBoard(
  WidgetTester tester,
  Widget home, {
  required ThemeData theme,
  List overrides = const [],
}) async {
  tester.view.physicalSize = _board;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (context, app) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: app!),
        home: home,
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('splash, $name', (tester) async {
      await pumpBoard(tester, const LaunchOverlay(child: SizedBox.shrink()), theme: theme);
      await tester.pump();
      await expectLater(find.byType(LaunchOverlay), matchesGoldenFile('splash_$name.png'));
    }, skip: !Platform.isWindows);
  }

  group('app screens', () {
    var now = DateTime(2026, 11, 29, 10);

    setUp(() async {
      await openMemoryBoxes();
      VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
      await ProfileRepository().completeOnboarding(
        const UserProfile(
          motivationTypes: [MotivationType.career],
          preferredReelLength: 30,
          displayName: 'Linh',
        ),
      );
      await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Tương lai'));
      for (final (id, name, minutes) in [
        ('h1', 'Ôn Toán rời rạc', 30),
        ('h2', 'Đọc giáo trình CSC10003', 25),
        ('h3', 'Viết nhật ký', 10),
      ]) {
        await HabitRepository().save(
          Habit(id: id, goalId: 'g1', name: name, minMinutesPerDay: minutes, startDate: now),
        );
      }
    });
    tearDown(() async => Hive.close());

    for (final brightness in Brightness.values) {
      testWidgets('today, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _board, clock: () => now);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('today_${brightness.name}.png'),
        );
      }, skip: !Platform.isWindows);

      testWidgets('plan sheet, focus and summary, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _board, clock: () => now);
        final app = find.byType(MaterialApp);

        await tapAndSettle(tester, find.text(AppStrings.changePlan));
        await expectLater(app, matchesGoldenFile('plan_sheet_${brightness.name}.png'));
        await tapAndSettle(tester, find.text(AppStrings.planApply));

        await holdToStart(tester);
        await tapAndSettle(tester, find.text('Vào học thôi'));
        await expectLater(app, matchesGoldenFile('focus_${brightness.name}.png'));

        now = now.add(const Duration(minutes: 35));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(find.byType(SummaryScreen), findsOneWidget);
        await expectLater(app, matchesGoldenFile('summary_${brightness.name}.png'));
        now = DateTime(2026, 11, 29, 10);
      }, skip: !Platform.isWindows);

      testWidgets('habits and the habit form, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _board, clock: () => now);
        final app = find.byType(MaterialApp);

        await tapAndSettle(
          tester,
          find.widgetWithText(NavigationDestination, AppStrings.tabHabits),
        );
        await expectLater(app, matchesGoldenFile('habits_${brightness.name}.png'));

        await tapAndSettle(tester, find.byTooltip('Tạo thói quen'));
        await expectLater(app, matchesGoldenFile('habit_form_${brightness.name}.png'));
      }, skip: !Platform.isWindows);

      testWidgets('progress and achievements, ${brightness.name}', (tester) async {
        await MockData.createDemoData(now: now);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester, size: _board, clock: () => now);
        final app = find.byType(MaterialApp);

        await tapAndSettle(
          tester,
          find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
        );
        await expectLater(app, matchesGoldenFile('progress_${brightness.name}.png'));
        await tapAndSettle(tester, find.text(AppStrings.progressSessions));
        await expectLater(app, matchesGoldenFile('progress_sessions_${brightness.name}.png'));

        // A new ProviderScope (no overrides) needs the app taken down first.
        await tester.pumpWidget(const SizedBox.shrink());
        await pumpBoard(
          tester,
          const AchievementsScreen(),
          theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('achievements_${brightness.name}.png'),
        );
      }, skip: !Platform.isWindows);

      testWidgets('settings, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(
          tester,
          size: _board,
          clock: () => now,
          overrides: accountOverrides(FakeAuthService(), InMemoryRemoteStore()),
        );
        await tapAndSettle(tester, find.byTooltip(AppStrings.settings));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('settings_${brightness.name}.png'),
        );
      }, skip: !Platform.isWindows);

      testWidgets('sign in and sign up, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(
          tester,
          size: _board,
          clock: () => now,
          overrides: accountOverrides(FakeAuthService(), InMemoryRemoteStore()),
        );
        final router = GoRouter.of(tester.element(find.byType(NavigationBar)));
        router.push(AppRoutes.accountSignIn);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('sign_in_${brightness.name}.png'),
        );
        router.pushReplacement(AppRoutes.accountSignUp);
        await tester.pumpAndSettle();
        final page = find.byType(Scrollable).last;
        await tester.scrollUntilVisible(find.text(AppStrings.privacyAgree), 200, scrollable: page);
        await tapAndSettle(tester, find.text(AppStrings.privacyAgree));
        await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('sign_up_${brightness.name}.png'),
        );
      }, skip: !Platform.isWindows);
    }
  });
}
