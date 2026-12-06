// 3.5 Dizzy's settings, "Xem thử" and one-time messages (spec 037 T033, T040, T041, T042), and the
// evening start nudge replacing the plan reminder of the same day (ADR-0022).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/diji_settings_repository.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/term_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/diji_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/diji_preview_screen.dart';
import 'package:focus_app/services/diji_notifier.dart';
import 'package:focus_app/services/diji_rules.dart';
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

  Future<void> open(WidgetTester tester, String route, {FakeNativeBridge? native}) async {
    await pumpApp(tester, size: _phone, clock: () => now, diji: diji, native: native);
    container(tester).read(routerProvider).go(route);
    await tester.pumpAndSettle();
    // Dizzy's refresh on open waits a moment for a tapped button.
    await tester.pump(const Duration(seconds: 2));
  }

  Future<void> choose(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, finder);
  }

  group('Cài đặt Dizzy', () {
    testWidgets('three tones, Nhẹ nhàng until the student chooses', (tester) async {
      await open(tester, AppRoutes.dijiSettings);

      expect(find.text(AppStrings.dijiToneGentle), findsOneWidget);
      expect(find.text(AppStrings.dijiToneDirect), findsOneWidget);
      expect(find.text(AppStrings.dijiTonePersistent), findsOneWidget);
      expect(DijiSettingsRepository().settings.tone, DijiTone.gentle);
      expect(DijiSettingsRepository().settings.dailyStart, isFalse);
      expect(find.text(AppStrings.dijiToneGentleNote), findsOneWidget);
    });

    testWidgets('Kiên trì is saved, its limits are written under it and the 2/5/10 choice goes', (
      tester,
    ) async {
      await open(tester, AppRoutes.dijiSettings);

      await choose(tester, find.text(AppStrings.dijiTonePersistent));

      expect(DijiSettingsRepository().settings.tone, DijiTone.persistent);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('diji-tone-note'))).data,
        AppStrings.dijiTonePersistentNote,
      );
      expect(find.text(AppStrings.dijiPersistentThreshold), findsOneWidget);
      expect(find.text(AppStrings.dijiMinutes(10)), findsNothing);
    });

    testWidgets('the daily switch has its limits under it and a send time', (tester) async {
      await open(tester, AppRoutes.dijiSettings);
      expect(find.text(AppStrings.dijiDailyNote), findsOneWidget);
      expect(find.text(AppStrings.dijiDailyAfternoon), findsNothing);

      await choose(tester, find.byKey(const ValueKey('diji-daily')));
      expect(DijiSettingsRepository().settings.dailyStart, isTrue);
      expect(find.text(AppStrings.dijiDailyAsk), findsOneWidget);

      await choose(tester, find.text(AppStrings.dijiDailyAfternoon));
      expect(DijiSettingsRepository().settings.sendMinute, 15 * 60);
      expect(find.text(AppStrings.dijiDailyAt('15:00')), findsOneWidget);
    });

    testWidgets('turning the daily switch on asks for a missing notification permission', (
      tester,
    ) async {
      final native = FakeNativeBridge(notification: false);
      await open(tester, AppRoutes.dijiSettings, native: native);

      await choose(tester, find.byKey(const ValueKey('diji-daily')));

      expect(native.opened, isNotEmpty);
    });

    testWidgets('the Xem thử row opens the preview', (tester) async {
      await open(tester, AppRoutes.dijiSettings);

      await choose(tester, find.byKey(const ValueKey('diji-preview')));

      expect(find.byType(DijiPreviewScreen), findsOneWidget);
    });

    testWidgets('elsewhere the daily switch and the preview are hidden', (tester) async {
      diji = FakeDijiNotifications(isSupported: false);
      await open(tester, AppRoutes.dijiSettings);

      expect(find.byKey(const ValueKey('diji-daily')), findsNothing);
      expect(find.byKey(const ValueKey('diji-preview')), findsNothing);
    });
  });

  group('Xem thử', () {
    testWidgets('a tone sends its samples 5 seconds after the tap', (tester) async {
      await open(tester, AppRoutes.dijiPreview);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('preview-gentle')),
          matching: find.text(AppStrings.dijiPreviewSend),
        ),
      );
      await tester.pump();
      expect(find.text(AppStrings.dijiPreviewWaiting(2)), findsOneWidget);
      expect(diji.shown, isEmpty);

      await tester.pump(const Duration(seconds: 4));
      expect(diji.shown, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(diji.shown, hasLength(1));
      await tester.pump(const Duration(seconds: 5));
      expect(diji.shown, hasLength(2));
      await tester.pump();
      expect(find.text(AppStrings.dijiPreviewDone), findsOneWidget);
    });

    testWidgets('Kiên trì sends five steps 5 seconds apart, each with its buttons', (tester) async {
      await open(tester, AppRoutes.dijiPreview);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('preview-persistent')),
          matching: find.text(AppStrings.dijiPreviewSend),
        ),
      );
      for (var i = 1; i <= 5; i++) {
        await tester.pump(const Duration(seconds: 5));
        expect(diji.shown, hasLength(i));
      }

      expect(diji.shown.map((n) => n.labelAt(0)), [
        'Quay lại học',
        'Về học 5 phút',
        'Xem 1 clip',
        'Học 2 phút',
        'Mở Focus',
      ]);
      expect(diji.shown.every((n) => n.channel == DijiChannel.persistent), isTrue);
    });

    testWidgets('the daily sample has no "Để sau" and no "Lý do"', (tester) async {
      await open(tester, AppRoutes.dijiPreview);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('preview-daily')),
          matching: find.text(AppStrings.dijiPreviewSend),
        ),
      );
      await tester.pump(const Duration(seconds: 10));

      expect(diji.shown, hasLength(2));
      expect(diji.shown.first.labelAt(0), 'Coi việc hôm nay');
      for (final notice in diji.shown) {
        expect(notice.labelAt(1), 'Nhận động lực');
        expect(notice.title.contains('Lý do'), isFalse);
      }
    });

    testWidgets('works with animations removed', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await open(tester, AppRoutes.dijiPreview);

      expect(find.byKey(const ValueKey('preview-gentle')), findsOneWidget);
    });

    testWidgets('elsewhere the samples say they are Android only', (tester) async {
      diji = FakeDijiNotifications(isSupported: false);
      await open(tester, AppRoutes.dijiPreview);

      expect(find.text(AppStrings.dijiPreviewAndroidOnly), findsOneWidget);
    });
  });

  group('Hôm nay: one-time messages', () {
    testWidgets('nothing is owed: nothing shows', (tester) async {
      await open(tester, AppRoutes.today);

      expect(find.byKey(const ValueKey('dizzy-ask-time')), findsNothing);
      expect(find.byKey(const ValueKey('dizzy-tone-back')), findsNothing);
      expect(find.byKey(const ValueKey('dizzy-less')), findsNothing);
    });

    testWidgets('no send time: Dizzy asks once; an answer saves it', (tester) async {
      await DijiSettingsRepository().save(const DijiSettings(dailyStart: true));
      await open(tester, AppRoutes.today);

      expect(find.text(AppStrings.dizzyAskTime), findsOneWidget);
      await tapAndSettle(tester, find.text(AppStrings.dijiDailyEvening));

      expect(DijiSettingsRepository().settings.sendMinute, 19 * 60);
      expect(find.byKey(const ValueKey('dizzy-ask-time')), findsNothing);
    });

    testWidgets('skipping the question keeps part B off', (tester) async {
      await DijiSettingsRepository().save(const DijiSettings(dailyStart: true));
      await open(tester, AppRoutes.today);

      await tapAndSettle(tester, find.text(AppStrings.dizzyAskLater));

      expect(DijiSettingsRepository().settings.dailyStart, isFalse);
      expect(find.byKey(const ValueKey('dizzy-ask-time')), findsNothing);
    });

    testWidgets('tone-back and less-daily show once each, then are gone', (tester) async {
      await DijiSettingsRepository().save(
        const DijiSettings(toneBackNotice: true, lessNotice: true),
      );
      await open(tester, AppRoutes.today);

      expect(find.text(AppStrings.dizzyToneBack), findsOneWidget);
      expect(find.text(AppStrings.dizzyLess), findsOneWidget);
      await tapAndSettle(tester, find.text(AppStrings.dizzyGotIt).first);
      await tapAndSettle(tester, find.text(AppStrings.dizzyGotIt).first);

      final saved = DijiSettingsRepository().settings;
      expect(saved.toneBackNotice || saved.lessNotice, isFalse);
      expect(find.text(AppStrings.dizzyToneBack), findsNothing);
    });
  });

  group('evening start nudge and the plan reminder', () {
    Future<void> goal(DateTime date) => TermRepository().save(
      Term(
        id: 't1',
        level: StudyLevel.university,
        createdAt: now,
        start: now,
        end: date,
        midtermDate: date,
        finalDate: DateTime(now.year, now.month, now.day + 60),
        subjects: const [Subject(id: 's1', name: 'Giải tích', previous: 7, target: 8)],
      ),
    );

    testWidgets('part B off: the plan reminder of that day stays', (tester) async {
      await goal(DateTime(now.year, now.month, now.day + 4));
      await open(tester, AppRoutes.today);

      final days = container(tester)
          .read(planRemindersProvider)
          .map((r) => DijiRules.dayOf(r.at))
          .toSet();

      expect(days, contains(DijiRules.dayOf(DateTime(now.year, now.month, now.day + 1))));
    });

    testWidgets('part B on near a goal: the evening nudge takes that day, the reminder goes', (
      tester,
    ) async {
      await DijiSettingsRepository().save(const DijiSettings(dailyStart: true, sendMinute: 450));
      await goal(DateTime(now.year, now.month, now.day + 4));
      await open(tester, AppRoutes.today);
      final app = container(tester);
      final tomorrow = DijiRules.dayOf(DateTime(now.year, now.month, now.day + 1));

      final reminders = app.read(planRemindersProvider).map((r) => DijiRules.dayOf(r.at)).toSet();
      final evenings = app.read(dijiDailyPlanProvider).where((n) => n.evening).map((n) => n.day);

      expect(evenings, contains(tomorrow));
      expect(reminders, isNot(contains(tomorrow)));
      // The final exam reminder, two months away, is not touched.
      expect(reminders, isNotEmpty);
    });
  });
}
