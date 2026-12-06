// 3.5 Diji during a session (spec 032 user stories 1 to 4): the notifications while away, the
// sheet and buttons on return, the one clip, the way back and the settings. Pearls never change.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/diji_settings_repository.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/diji_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/diji_back_screen.dart';
import 'package:focus_app/screens/diji_pick_screen.dart';
import 'package:focus_app/screens/focus_screen.dart';
import 'package:focus_app/screens/motivation_screen.dart';
import 'package:focus_app/services/diji_config.dart';
import 'package:focus_app/services/diji_notifier.dart';
import 'package:focus_app/services/diji_rules.dart';
import 'package:focus_app/services/reel_recommender.dart';
import 'package:focus_app/widgets/diji/diji_sheet.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

void main() {
  late DateTime now;
  late FakeDijiNotifications diji;

  setUp(() async {
    await openMemoryBoxes();
    // This afternoon: quiet hours hide nothing, and events (timed by the real clock) are today's.
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 15);
    diji = FakeDijiNotifications();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 45, startDate: now),
    );
  });

  tearDown(() async => Hive.close());

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  /// A running 45 minute session on the Focus screen.
  Future<ProviderContainer> study(WidgetTester tester) async {
    await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
    final app = container(tester);
    final habit = HabitRepository().getAll().single;
    app.read(focusSessionProvider.notifier).start(habit: habit, minutes: 45);
    app.read(routerProvider).go(AppRoutes.focus);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return app;
  }

  /// Leaves DisGret for [away], letting Diji's timers run.
  Future<void> leave(WidgetTester tester, Duration away, {bool alreadyGone = false}) async {
    if (!alreadyGone) hideApp(tester);
    await tester.pump();
    var left = away;
    while (left > Duration.zero) {
      final step = left > const Duration(minutes: 1) ? const Duration(minutes: 1) : left;
      now = now.add(step);
      await tester.pump(step);
      left -= step;
    }
  }

  Future<void> comeBack(WidgetTester tester) async {
    showApp(tester);
    await tester.pump();
    await tester.pump(DijiConfig.actionGrace);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('away: a gentle nudge, then one clip suggestion; back cancels the rest', (
    tester,
  ) async {
    await study(tester);

    await leave(tester, const Duration(minutes: 10));

    expect(diji.shown.map((n) => n.title), [AppStrings.dijiAwayTitle(5), AppStrings.dijiClipTitle]);
    expect(diji.shown.first.actions, [DijiAction.study, DijiAction.rest]);
    expect(diji.shown.last.actions, [DijiAction.clip, DijiAction.study]);

    await comeBack(tester);
    await leave(tester, const Duration(minutes: 20));

    // Two were used, so only the third and last comes.
    expect(diji.shown.length, 3);
    expect(diji.shown.last.title, AppStrings.dijiLastTitle(false));
    await comeBack(tester);
  });

  testWidgets('back before the threshold: nothing sent, the usual welcome', (tester) async {
    await study(tester);

    await leave(tester, const Duration(minutes: 3));
    await comeBack(tester);
    await tester.pump(const Duration(minutes: 3));

    expect(diji.shown, isEmpty);
    expect(diji.scheduled, isEmpty);
    expect(find.byType(DijiSheet), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('back after the threshold: Diji asks; "5 phút" leads to the way back', (
    tester,
  ) async {
    final app = await study(tester);
    final pearls = app.read(pearlBalanceProvider);

    await leave(tester, const Duration(minutes: 6));
    await comeBack(tester);

    expect(find.byType(DijiSheet), findsOneWidget);
    expect(find.text(AppStrings.dijiSheetClip), findsOneWidget);
    await tester.tap(find.text(AppStrings.dijiSheetStudy));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DijiBackScreen), findsOneWidget);
    expect(find.text(AppStrings.dijiBackBody(1)), findsOneWidget);

    await tester.ensureVisible(find.text(AppStrings.dijiBackStart));
    await tester.tap(find.text(AppStrings.dijiBackStart));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FocusScreen), findsOneWidget);

    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(AppStrings.dijiMilestoneDone), findsOneWidget);
    expect(app.read(focusSessionProvider).isRunning, isTrue);
    expect(app.read(pearlBalanceProvider), pearls);
  });

  testWidgets('"Mình cần nghỉ thật" starts an intentional break', (tester) async {
    final app = await study(tester);
    await leave(tester, const Duration(minutes: 6));
    await comeBack(tester);

    await tester.tap(find.text(AppStrings.dijiSheetBreak));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(app.read(focusSessionProvider).breakRemaining, isNotNull);
    // A break is silent.
    final shown = diji.shown.length;
    await leave(tester, const Duration(minutes: 6));
    expect(diji.shown.length, shown);
    await comeBack(tester);
  });

  testWidgets('"Hôm nay đừng nhắc nữa" silences sheet and notifications', (tester) async {
    await study(tester);
    await leave(tester, const Duration(minutes: 6));
    await comeBack(tester);

    await tester.ensureVisible(find.text(AppStrings.dijiMuteToday));
    await tester.tap(find.text(AppStrings.dijiMuteToday));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(DijiSettingsRepository().settings.mutedOn, DijiRules.dayOf(now));
    final shown = diji.shown.length;
    await leave(tester, const Duration(minutes: 11));
    await comeBack(tester);
    expect(diji.shown.length, shown);
    expect(find.byType(DijiSheet), findsNothing);
  });

  testWidgets('switched off: no notification and no Diji sheet', (tester) async {
    await DijiSettingsRepository().save(const DijiSettings(enabled: false));
    await study(tester);

    await leave(tester, const Duration(minutes: 11));
    await comeBack(tester);

    expect(diji.shown, isEmpty);
    expect(find.byType(DijiSheet), findsNothing);
  });

  testWidgets('the intervention already spoke: Diji stays silent', (tester) async {
    final app = await study(tester);
    hideApp(tester);
    await tester.pump();
    app.read(focusSessionProvider.notifier).onInterventionShown();
    await tester.pump();

    await leave(tester, const Duration(minutes: 11), alreadyGone: true);
    await comeBack(tester);

    expect(diji.shown, isEmpty);
    expect(find.byType(DijiSheet), findsNothing);
  });

  testWidgets('a tapped button wins over the sheet', (tester) async {
    await study(tester);
    await leave(tester, const Duration(minutes: 6));

    showApp(tester);
    diji.tap(DijiAction.study);
    await tester.pump();
    await tester.pump(DijiConfig.actionGrace);
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(DijiBackScreen), findsOneWidget);
    expect(find.byType(DijiSheet), findsNothing);
  });

  testWidgets('one clip with its true reason, then the way back', (tester) async {
    await study(tester);
    await leave(tester, const Duration(minutes: 6));
    await comeBack(tester);

    await tester.tap(find.text(AppStrings.dijiSheetClip));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DijiPickScreen), findsOneWidget);

    // The pick ignores the pinned clip and only claims a reason the clip carries.
    // Without a host address only the clips inside the app can be offered (spec 035).
    final pick =
        ReelRecommender([
          for (final reel in testReels)
            if (!reel.isCloud) reel,
        ]).recommend(
          ProfileRepository().profile,
          ReelContext.distracted,
          const [],
          now: now,
          ignorePins: true,
        );
    expect(pick, hasLength(1));
    final family = pick.single.tags.contains(MotivationType.family);
    expect(
      find.text(AppStrings.dijiPickBecause(MotivationType.family.label)),
      family ? findsOneWidget : findsNothing,
    );
    expect(find.text(pick.single.title), findsOneWidget);

    final watch = find.text(AppStrings.dijiPickWatch(pick.single.lengthSec));
    await tester.ensureVisible(watch);
    await tester.tap(watch);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MotivationScreen), findsOneWidget);
    expect(find.text(pick.single.title), findsOneWidget);

    await tester.tap(find.text(AppStrings.goStudy));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DijiBackScreen), findsOneWidget);
  });

  testWidgets('without a session the Diji screens lead to Hôm nay', (tester) async {
    await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
    final app = container(tester);
    for (final route in [AppRoutes.dijiPick, AppRoutes.dijiBack]) {
      app.read(routerProvider).go(route);
      await tester.pumpAndSettle();
      expect(find.byType(DijiBackScreen), findsNothing);
      expect(find.byType(DijiPickScreen), findsNothing);
    }
    diji.tap(DijiAction.study);
    await tester.pumpAndSettle();
    expect(find.byType(DijiBackScreen), findsNothing);
  });

  group('settings', () {
    Future<void> open(WidgetTester tester, {FakeNativeBridge? native}) async {
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji, native: native);
      container(tester).read(routerProvider).go(AppRoutes.dijiSettings);
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, finder);
    }

    testWidgets('every choice is saved', (tester) async {
      await open(tester);

      // Top to bottom: the page is longer since spec 037, so a lower row is not built until it
      // scrolls near.
      await choose(tester, find.byKey(const ValueKey('diji-enabled')));
      await choose(tester, find.text(AppStrings.dijiMinutes(10)));
      await choose(tester, find.text(AppStrings.dijiToneDirect));
      await choose(tester, find.byKey(const ValueKey('diji-clips')));

      final saved = DijiSettingsRepository().settings;
      expect(saved.thresholdMinutes, 10);
      expect(saved.tone, DijiTone.direct);
      expect(saved.suggestClip, isFalse);
      expect(saved.enabled, isFalse);
      expect(container(tester).read(dijiSettingsProvider).enabled, isFalse);
      expect(find.text(AppStrings.dijiOnlyInSession), findsOneWidget);
    });

    testWidgets('Android: the privacy sentence stands with the permission button', (tester) async {
      await open(tester, native: FakeNativeBridge(notification: false));

      await tester.scrollUntilVisible(find.text(AppStrings.dijiAllowNotifications), 300);
      expect(find.text(AppStrings.dijiPrivacy), findsOneWidget);
      expect(find.byKey(const ValueKey('diji-quiet')), findsOneWidget);
      expect(find.text(AppStrings.dijiDenied), findsOneWidget);
    });

    testWidgets('elsewhere the Android-only parts are hidden', (tester) async {
      diji = FakeDijiNotifications(isSupported: false);
      await open(tester);

      expect(find.byKey(const ValueKey('diji-quiet')), findsNothing);
      expect(find.text(AppStrings.dijiAllowNotifications), findsNothing);
      expect(find.text(AppStrings.dijiAllowed), findsNothing);
      expect(find.text(AppStrings.dijiFooter), findsNothing);
      expect(find.text(AppStrings.dijiPrivacy), findsOneWidget);
    });
  });
}
