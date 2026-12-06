// 3.5 Dizzy's Kiên trì ladder and daily start nudges in the running app (spec 037, ADR-0021 and
// ADR-0022): plan on leave, cancel on return, screen lock, swipes, caps, re-planning.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_reaction.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/diji_reaction_repository.dart';
import 'package:focus_app/data/repositories/diji_settings_repository.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/diji_copy.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/diji_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/services/diji_config.dart';
import 'package:focus_app/services/diji_notifier.dart';
import 'package:focus_app/screens/diji_pick_screen.dart';
import 'package:focus_app/services/native_bridge.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

void main() {
  late DateTime now;
  late FakeDijiNotifications diji;

  setUp(() async {
    await openMemoryBoxes();
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 15);
    diji = FakeDijiNotifications();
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

  Future<void> useSettings(DijiSettings settings) => DijiSettingsRepository().save(settings);

  Future<ProviderContainer> study(WidgetTester tester, {FakeNativeBridge? native}) async {
    await pumpApp(tester, size: _phone, clock: () => now, diji: diji, native: native);
    final app = container(tester);
    app
        .read(focusSessionProvider.notifier)
        .start(habit: HabitRepository().getAll().single, minutes: 45);
    app.read(routerProvider).go(AppRoutes.focus);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return app;
  }

  Future<void> leave(WidgetTester tester, Duration away, {bool gone = false}) async {
    if (!gone) hideApp(tester);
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
    await tester.pump(DijiConfig.actionGrace * 3);
    await tester.pump(const Duration(seconds: 1));
  }

  const persistent = DijiSettings(tone: DijiTone.persistent);

  group('Kiên trì ladder', () {
    testWidgets('five notifications at +2, +5, +8, +12, +20 with their own buttons', (
      tester,
    ) async {
      await useSettings(persistent);
      final app = await study(tester);

      hideApp(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(diji.scheduled.keys.toList()..sort(), DijiConfig.ladderIds);
      expect(diji.scheduled.values.map((n) => n.channel).toSet(), {DijiChannel.persistent});

      await leave(tester, const Duration(minutes: 21), gone: true);

      expect(diji.shown.length, 5);
      expect(diji.shown.map((n) => n.labels), [
        ['Quay lại học', 'Nghỉ có chủ đích'],
        ['Về học 5 phút', 'Nghỉ có chủ đích'],
        ['Xem 1 clip', 'Về học'],
        ['Học 2 phút', 'Mình cần nghỉ'],
        ['Mở Focus'],
      ]);
      expect(diji.shown[2].actions, [DijiAction.clip, DijiAction.study]);
      // Step 5: Dizzy sleeps, nothing more that day.
      expect(app.read(dijiSettingsProvider).sleptOn, isNotNull);
      final reactions = DijiReactionRepository().reactions;
      expect(reactions.deliveredOn(DijiFeature.ladder, app.read(dijiSettingsProvider).sleptOn!), 5);
      await comeBack(tester);
    });

    testWidgets('streak 0: step 2 speaks of starting again', (tester) async {
      await useSettings(persistent);
      await study(tester);

      await leave(tester, const Duration(minutes: 6));

      final second = diji.shown[1];
      final bank = DijiCopy.variants(DijiSituation.ladder2Zero, DijiTone.persistent);
      expect(bank.map((l) => l.title), contains(second.title));
      await comeBack(tester);
    });

    testWidgets('returning cancels what is left and counts what was delivered', (tester) async {
      await useSettings(persistent);
      await study(tester);

      await leave(tester, const Duration(minutes: 6));
      expect(diji.shown.length, 2);
      // Both are still in the notification shade: not swiped.
      diji.active = {...DijiConfig.ladderIds};
      await comeBack(tester);

      expect(diji.scheduled, isEmpty);
      expect(diji.cancels, greaterThan(0));
      final items = DijiReactionRepository().reactions.items;
      expect(items.where((r) => r.delivered).length, 2);
      expect(items.where((r) => !r.delivered), isEmpty);
      expect(items.where((r) => r.delivered).every((r) => r.answeredAt != null), isTrue);
      await leave(tester, const Duration(minutes: 30));
      // The caps hold: five per session, 2 used, so at most 3 more.
      expect(diji.shown.length, lessThanOrEqualTo(5));
      await comeBack(tester);
    });

    testWidgets('a locked or switched-off screen when leaving plans nothing', (tester) async {
      await useSettings(persistent);
      await study(tester, native: FakeNativeBridge(screen: const ScreenStatus(interactive: false)));

      await leave(tester, const Duration(minutes: 10));

      expect(diji.scheduled, isEmpty);
      expect(diji.shown, isEmpty);
    });

    testWidgets('the screen turning off while away cancels the plan', (tester) async {
      await useSettings(persistent);
      final native = FakeNativeBridge();
      await study(tester, native: native);

      hideApp(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(diji.scheduled, isNotEmpty);

      native.emit(NativeAction.screenOff);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await leave(tester, const Duration(minutes: 10), gone: true);

      expect(diji.scheduled, isEmpty);
      expect(diji.shown, isEmpty);
    });

    testWidgets('the screen turning off while the plan is still being made plans nothing', (
      tester,
    ) async {
      await useSettings(persistent);
      final native = FakeNativeBridge();
      await study(tester, native: native);

      // Found on the emulator: the broadcast arrives before the screen state answers.
      hideApp(tester);
      native.emit(NativeAction.screenOff);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await leave(tester, const Duration(minutes: 10), gone: true);

      expect(diji.scheduled, isEmpty);
      expect(diji.shown, isEmpty);
    });

    testWidgets('a ladder left by a killed process is dropped when the app opens', (tester) async {
      await useSettings(persistent);
      diji.scheduled[7001] = const DijiNotice(title: 't', body: 'b', actions: []);

      await study(tester);

      expect(diji.scheduled.containsKey(7001), isFalse);
    });

    testWidgets('Nhẹ nhàng and Thẳng thắn keep the old behaviour, no ladder', (tester) async {
      await useSettings(const DijiSettings());
      await study(tester);

      await leave(tester, const Duration(minutes: 6));

      expect(diji.shown, hasLength(1));
      expect(diji.shown.single.channel, DijiChannel.classic);
      await comeBack(tester);
    });

    testWidgets('eight a day: nothing more is planned once eight were delivered', (tester) async {
      await useSettings(persistent);
      final repo = DijiReactionRepository();
      final day = DijiRulesDay.of(now);
      for (var i = 0; i < DijiConfig.maxLadderPerDay; i++) {
        await repo.add(
          DijiReaction(
            id: i + 1,
            feature: DijiFeature.ladder,
            situation: 'ladder1',
            day: day,
            plannedAt: now.subtract(Duration(minutes: 100 - i)),
            deliveredAt: now.subtract(Duration(minutes: 100 - i)),
            answeredAt: now.subtract(Duration(minutes: 99 - i)),
          ),
        );
      }
      await study(tester);

      await leave(tester, const Duration(minutes: 30));

      expect(diji.scheduled, isEmpty);
      expect(diji.shown, isEmpty);
    });

    testWidgets('two swipes in a row: Nhẹ nhàng from the next day and one message owed', (
      tester,
    ) async {
      await useSettings(persistent);
      final app = await study(tester);

      await leave(tester, const Duration(minutes: 6));
      expect(diji.shown.length, 2);
      // Both left the shade without a tap.
      diji.active = const {};
      await comeBack(tester);
      await tester.pump(const Duration(seconds: 2));

      final settings = app.read(dijiSettingsProvider);
      expect(settings.toneRevertFrom, isNotNull);
      expect(settings.toneBackNotice, isTrue);
      // Still Kiên trì today; Nhẹ nhàng from the next day.
      expect(settings.effectiveTone(DijiRulesDay.of(now)), DijiTone.persistent);
      expect(
        settings.effectiveTone(DijiRulesDay.of(now.add(const Duration(days: 1)))),
        DijiTone.gentle,
      );
    });

    testWidgets('a tapped notification is an answer, not a swipe', (tester) async {
      await useSettings(persistent);
      final app = await study(tester);

      await leave(tester, const Duration(minutes: 6));
      diji.active = const {};
      diji.tap(DijiAction.study);
      await comeBack(tester);
      await tester.pump(const Duration(seconds: 2));

      expect(app.read(dijiSettingsProvider).toneRevertFrom, isNull);
      expect(DijiReactionRepository().reactions.swipesInARow(DijiFeature.ladder), 0);
    });

    testWidgets('turning the persistent tone off is recorded on the phone', (tester) async {
      await useSettings(persistent);
      final app = await study(tester);
      await leave(tester, const Duration(minutes: 3));
      await comeBack(tester);

      await app.read(dijiSettingsProvider.notifier).change(const DijiSettings());

      expect(DijiReactionRepository().reactions.turnedOffCount, 1);
    });
  });

  group('daily start nudges', () {
    const on = DijiSettings(dailyStart: true, sendMinute: 16 * 60);

    testWidgets('planned for three days when the app opens; text from the tasks', (tester) async {
      await useSettings(on);
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
      await tester.pump(const Duration(seconds: 2));

      expect(diji.daily, isNotEmpty);
      final days = DijiRulesDays.of(diji.daily, now);
      expect(days.length, lessThanOrEqualTo(3));
      // Today 16:00 and 17:00 (nothing ticked), buttons without "Để sau".
      final first = diji.daily.first;
      expect(first.notice.channel, DijiChannel.daily);
      expect(first.notice.actions, [DijiAction.todayList, DijiAction.motivation]);
      expect(first.notice.labels, isEmpty);
      expect(first.notice.labelAt(0), 'Coi việc hôm nay');
      expect(first.notice.labelAt(1), 'Nhận động lực');
      for (final item in diji.daily) {
        expect(item.notice.actions.map((a) => a.label), isNot(contains('Để sau')));
        expect(item.notice.title.contains('Lý do'), isFalse);
        expect(item.notice.body.contains('Ôn Toán'), isFalse);
      }
      expect(
        DijiReactionRepository().reactions.items.where((r) => r.feature == DijiFeature.daily),
        isNotEmpty,
      );
    });

    testWidgets('ticking the only task plans today again and the follow-up goes', (tester) async {
      await useSettings(on);
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
      await tester.pump(const Duration(seconds: 2));
      final todayBefore = diji.daily.where((n) => n.at.day == now.day).length;
      expect(todayBefore, 2);

      final app = container(tester);
      await app
          .read(habitLogsProvider.notifier)
          .setDoneToday(HabitRepository().getAll().single, done: true);
      await tester.pump(const Duration(seconds: 2));

      expect(diji.daily.where((n) => n.at.day == now.day), isEmpty);
      expect(diji.daily, isNotEmpty);
    });

    testWidgets('off by default: nothing is planned', (tester) async {
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
      await tester.pump(const Duration(seconds: 2));

      expect(diji.daily, isEmpty);
    });

    testWidgets('a tapped button opens the right screen without a session', (tester) async {
      await useSettings(on);
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
      await tester.pump(const Duration(seconds: 2));
      final app = container(tester);

      diji.tapDaily(DijiAction.openPlan);
      await tester.pump(const Duration(seconds: 1));
      expect(app.read(routerProvider).state.uri.path, AppRoutes.progress);

      diji.tapDaily(DijiAction.todayList);
      await tester.pump(const Duration(seconds: 1));
      expect(app.read(routerProvider).state.uri.path, AppRoutes.today);
      expect(app.read(focusSessionProvider).isRunning, isFalse);
    });

    testWidgets('"Nhận động lực" opens exactly one clip without a session, back to Hôm nay', (
      tester,
    ) async {
      VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
      await useSettings(on);
      await pumpApp(tester, size: _phone, clock: () => now, diji: diji);
      await tester.pump(const Duration(seconds: 2));
      final app = container(tester);

      diji.tapDaily(DijiAction.motivation);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DijiPickScreen), findsOneWidget);
      expect(app.read(focusSessionProvider).isRunning, isFalse);

      // The clip route is allowed without a session (it does not bounce to Hôm nay).
      final reel = app.read(routerProvider).state.uri;
      expect(reel.path, AppRoutes.dijiPick);
      app.read(routerProvider).go(AppRoutes.dijiDailyClip('r1'));
      await tester.pump(const Duration(seconds: 1));
      expect(app.read(routerProvider).state.uri.path, AppRoutes.motivation);
      expect(app.read(routerProvider).state.uri.queryParameters['from'], 'diji_daily');
    });
  });
}

/// Day helpers kept next to the tests.
class DijiRulesDay {
  static String of(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
}

class DijiRulesDays {
  static Set<String> of(List<DijiPlannedNotice> items, DateTime now) => {
    for (final item in items) DijiRulesDay.of(item.at),
  };
}
