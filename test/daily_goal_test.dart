// 5.1 The daily minutes goal (spec 038, ADR-0013 allow-list since 2026-12-08): what is accepted,
// that it travels between the phone and the web through the account, and the phone's setting and
// goal line.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/daily_goal.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/mock_data.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/sync_journal.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/account_providers.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/services/sync_engine.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/fake_auth_service.dart';
import 'fakes/in_memory_remote_store.dart';
import 'test_helpers.dart';

const _email = 'an@example.com';
const _password = 'matkhau123';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  test('a goal is a whole number of minutes in a day', () {
    expect(parseDailyMinutes(' 45 '), 45);
    expect(parseDailyMinutes('1440'), maxDailyMinutes);
    for (final bad in ['', '0', '-5', '1441', '1.5', 'nhiều']) {
      expect(parseDailyMinutes(bad), isNull, reason: bad);
    }
  });

  group('sync', () {
    late FakeAuthService auth;
    late InMemoryRemoteStore remote;

    setUp(() {
      auth = FakeAuthService()..addUser(_email, _password);
      remote = InMemoryRemoteStore();
    });

    SyncEngine engine() => SyncEngine(
      auth: auth,
      remote: remote,
      journal: SyncJournal.shared,
      account: AccountRepository(),
    );

    Future<void> signIn() async => engine().firstLogin(await auth.signIn(_email, _password));

    Object? online() => remote.accounts.values.single.values
        .firstWhere((r) => r.key == 'daily_minutes_goal')
        .data!['value'];

    test('set before signing in, then changed: another device gets the latest', () async {
      await ProfileRepository().saveDailyMinutesGoal(25);
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
      );
      await signIn();
      expect(online(), 25);

      await ProfileRepository().saveDailyMinutesGoal(90);
      await engine().syncNow();
      expect(online(), 90);

      await auth.signOut();
      await HiveBoxes.clearUserData();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(dailyMinutesProvider), isNull);
      await signIn();
      container.read(appDataActionsProvider).reloadAll();
      expect(container.read(dailyMinutesProvider), 90);
    });

    test('signing out removes it from the device', () async {
      await ProfileRepository().saveDailyMinutesGoal(25);
      await HiveBoxes.clearAccountData();
      expect(ProfileRepository().dailyMinutesGoal, isNull);
    });
  });

  testWidgets('phone: Cài đặt edits the goal and the focus chart draws it', (tester) async {
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    // Tiến độ shows its charts only once there is history.
    await MockData.createDemoData(now: DateTime.now());
    await pumpApp(
      tester,
      size: const Size(390, 844),
      overrides: [accountsAvailableProvider.overrideWithValue(false)],
    );
    await tapAndSettle(tester, find.byTooltip(AppStrings.settings));
    expect(find.text(AppStrings.dailyMinutesDefault(60)), findsOneWidget);

    await tapAndSettle(tester, find.text(AppStrings.dailyMinutesLabel));
    await tester.enterText(find.byType(TextField), '0');
    await tapAndSettle(tester, find.text(AppStrings.save));
    expect(find.text(AppStrings.dailyMinutesInvalid), findsOneWidget);
    expect(ProfileRepository().dailyMinutesGoal, isNull);

    await tester.enterText(find.byType(TextField), '45');
    await tapAndSettle(tester, find.text(AppStrings.save));
    expect(ProfileRepository().dailyMinutesGoal, 45);
    expect(find.text(AppStrings.dailyMinutesValue(45)), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip(AppStrings.back));
    await tapAndSettle(tester, find.widgetWithText(NavigationDestination, AppStrings.tabProgress));
    await tapAndSettle(tester, find.text(AppStrings.progressSessions));
    await tester.scrollUntilVisible(
      find.text(AppStrings.dailyMinutesGoalLine(45)),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // Drawn inside the plot, not clipped above a week of short days.
    final plot = tester.getRect(find.byKey(const ValueKey('focus-plot')));
    final line = tester.getRect(find.byKey(const ValueKey('focus-goal-line')));
    expect(line.top, greaterThanOrEqualTo(plot.top));
    expect(line.bottom, lessThanOrEqualTo(plot.bottom));
  });
}
