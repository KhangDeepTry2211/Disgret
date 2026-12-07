// 6.3 + 6.4 Accounts, the share profile and settings on the web (spec 038 T036, T070), with fakes:
// no Firebase, no network.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/sync_journal.dart';
import 'package:focus_app/data/sync_merge.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/l10n/web_account_strings.dart';
import 'package:focus_app/l10n/web_onboarding_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/web/account/web_accounts_phase.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/data/web_prefs_repository.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/web_providers.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import 'web_test_helpers.dart';

const _email = 'an@example.com';
const _password = 'matkhau123';

class _Starting extends WebAccountsPhaseNotifier {
  @override
  WebAccountsPhase build() => WebAccountsPhase.starting;
}

void main() {
  late FakeAuthService auth;
  late InMemoryRemoteStore remote;
  late FakeFriendsBackend friends;

  setUp(() async {
    await openMemoryBoxes();
    auth = FakeAuthService();
    remote = InMemoryRemoteStore();
    friends = FakeFriendsBackend();
  });
  tearDown(() async => Hive.close());

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));

  Future<void> go(WidgetTester tester, String route) async {
    containerOf(tester).read(webRouterProvider).go(route);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    String route = WebRoutes.settings,
    Size size = const Size(1440, 1400),
    bool accounts = true,
    List<Override> overrides = const [],
  }) async {
    await pumpWeb(
      tester,
      size: size,
      overrides: [
        if (accounts) ...accountOverrides(auth, remote, friends: friends),
        ...overrides,
      ],
    );
    await go(tester, route);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(WebButton, label).first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextField, label), text);
    await tester.pump();
  }

  Future<void> signIn(WidgetTester tester) async {
    auth.addUser(_email, _password);
    await go(tester, WebRoutes.signIn);
    await type(tester, AppStrings.accountEmail, _email);
    await type(tester, AppStrings.accountPassword, _password);
    await tapButton(tester, AppStrings.accountSignIn);
  }

  Future<void> seedHabit() => HabitRepository().save(
    const Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25),
  );

  group('sync safety', () {
    test('saving a name is not a change to sync', () async {
      await ProviderContainer().read(profileProvider.notifier).setDisplayName('An');
      expect(ProfileRepository().profile?.displayName, 'An');
      expect(SyncJournal.shared.metaOf(HiveBoxes.profile, SyncScope.userKey), isNull);
    });

    test('moving guest data skips a profile that only holds a name', () async {
      await ProviderContainer().read(profileProvider.notifier).setDisplayName('An');
      await seedHabit();
      await SyncJournal.shared.clear();
      await SyncJournal.shared.journalAllExisting();
      final keys = [for (final record in SyncJournal.shared.pending()) record.key];
      expect(keys, contains('h1'));
      expect(keys, isNot(contains(SyncScope.userKey)));
    });
  });

  testWidgets('without Firebase settings the page says so and offers no sign-in', (tester) async {
    await open(tester, accounts: false);
    expect(find.text(WebAccount.notConfigured), findsOneWidget);
    expect(find.text(AppStrings.accountSignIn), findsNothing);
  });

  testWidgets('while accounts are connecting, sign-in says so', (tester) async {
    await open(
      tester,
      route: WebRoutes.signIn,
      accounts: false,
      overrides: [webAccountsPhaseProvider.overrideWith(_Starting.new)],
    );
    expect(find.text(WebAccount.starting), findsOneWidget);
    expect(find.text(WebAccount.failed), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  group('sign-up', () {
    testWidgets('under 13: no account is made and nothing is saved', (tester) async {
      await open(tester, route: WebRoutes.signUp);
      await tapButton(tester, WebAccount.ageNo);
      expect(find.text(WebAccount.underBody), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(auth.currentUser, isNull);
      expect(friends.consent, isEmpty);
      expect(Hive.box<dynamic>(HiveBoxes.account).isEmpty, isTrue);
    });

    testWidgets('13 or older: account, guest data moves, then the share profile', (tester) async {
      await seedHabit();
      await open(tester, route: WebRoutes.signUp);
      await tapButton(tester, WebAccount.ageYes);
      await type(tester, AppStrings.accountEmail, _email);
      await type(tester, AppStrings.accountPassword, 'ngan');
      await tapButton(tester, AppStrings.accountSignUp);
      expect(find.text(AppStrings.accountWeakPassword), findsWidgets);
      expect(auth.currentUser, isNull);

      await type(tester, AppStrings.accountPassword, _password);
      await tapButton(tester, AppStrings.accountSignUp);
      final uid = auth.currentUser!.uid;
      expect(remote.accounts[uid]!.keys, isNotEmpty);
      expect(friends.consent, isEmpty, reason: 'nothing shared before the student agrees');

      await type(tester, AppStrings.consentShareName, 'An');
      await type(tester, AppStrings.consentUsername, 'an.hoc');
      await tapButton(tester, WebAccount.profileSubmit);
      expect(friends.consent.keys, [uid]);
      expect(friends.profiles[uid]!.username, 'an.hoc');
      // A new student goes on to the setup (spec 038 phase 8).
      expect(find.text(WebOnboardingStrings.welcomeTitle), findsOneWidget);
      await go(tester, WebRoutes.settings);
      expect(find.text(WebAccount.handle('an.hoc')), findsOneWidget);
    });

    testWidgets('"Để sau" keeps the account without a profile', (tester) async {
      await open(tester, route: WebRoutes.signUp);
      await tapButton(tester, WebAccount.ageYes);
      await type(tester, AppStrings.accountEmail, _email);
      await type(tester, AppStrings.accountPassword, _password);
      await tapButton(tester, AppStrings.accountSignUp);
      await tapButton(tester, WebAccount.profileSkip);
      expect(auth.currentUser, isNotNull);
      expect(friends.profiles, isEmpty);
      expect(find.text(WebOnboardingStrings.welcomeTitle), findsOneWidget);
      await go(tester, WebRoutes.settings);
      expect(find.text(WebAccount.profileIntro), findsOneWidget);
    });
  });

  group('sign-in and out', () {
    testWidgets('a wrong password says so', (tester) async {
      auth.addUser(_email, _password);
      await open(tester, route: WebRoutes.signIn);
      await type(tester, AppStrings.accountEmail, _email);
      await type(tester, AppStrings.accountPassword, 'khong dung');
      await tapButton(tester, AppStrings.accountSignIn);
      expect(find.text(AppStrings.accountWrongCredentials), findsOneWidget);
    });

    testWidgets('data on both sides asks; Escape keeps the browser as it was', (tester) async {
      await seedHabit();
      auth.addUser(_email, _password);
      remote.seed(
        'uid1',
        const SyncRecord(box: 'goals', key: 'g9', data: {'id': 'g9'}, updatedAt: 1),
      );
      await open(tester, route: WebRoutes.signIn);
      await type(tester, AppStrings.accountEmail, _email);
      await type(tester, AppStrings.accountPassword, _password);
      await tapButton(tester, AppStrings.accountSignIn);
      expect(find.text(AppStrings.mergeTitle), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
      expect(HabitRepository().getById('h1'), isNotNull);
    });

    testWidgets('sign-out removes the account data and keeps the browser choices', (tester) async {
      await open(tester);
      await signIn(tester);
      expect(find.text(WebAccount.signedInAs(_email)), findsOneWidget);
      await seedHabit();
      await containerOf(tester).read(webPrefsProvider.notifier).set(WebPref.awayBlur, false);
      await tapButton(tester, AppStrings.accountSignOut);
      expect(find.text(WebAccount.signOutTitle), findsOneWidget);
      await tapButton(tester, WebAccount.cancel);
      expect(auth.currentUser, isNotNull);

      await tapButton(tester, AppStrings.accountSignOut);
      await tester.tap(find.widgetWithText(WebButton, AppStrings.accountSignOut).last);
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
      expect(HabitRepository().getById('h1'), isNull);
      expect(WebPrefsRepository().read(WebPref.awayBlur), isFalse);
      expect(find.text(WebAccount.guestIntro), findsOneWidget);
    });

    testWidgets('sign-out is off while a session runs', (tester) async {
      await seedStudyWeek();
      await open(tester);
      await signIn(tester);
      containerOf(tester)
          .read(focusSessionProvider.notifier)
          .start(habit: HabitRepository().getById('h1')!, minutes: 25);
      await tester.pump();
      final button = tester.widget<WebButton>(
        find.widgetWithText(WebButton, AppStrings.accountSignOut),
      );
      expect(button.onPressed, isNull);
      expect(find.text(AppStrings.accountSignOutDuringSession), findsOneWidget);
      containerOf(tester).read(focusSessionProvider.notifier).reset();
    });

    testWidgets('offline: still signed in, the change waits', (tester) async {
      await open(tester);
      await signIn(tester);
      remote.offline = true;
      await seedHabit();
      await tapButton(tester, AppStrings.accountSyncNow);
      expect(find.text(AppStrings.accountNotSynced), findsOneWidget);
      expect(find.text(WebAccount.signedInAs(_email)), findsOneWidget);
    });

    testWidgets('delete: needs the password, erases the profile and the account', (tester) async {
      await open(tester);
      await signIn(tester);
      await tapButton(tester, WebAccount.profileCreate);
      await type(tester, AppStrings.consentShareName, 'An');
      await type(tester, AppStrings.consentUsername, 'an.hoc');
      await tapButton(tester, WebAccount.profileSubmit);

      await tapButton(tester, AppStrings.accountDelete);
      await type(tester, WebAccount.deletePassword, 'sai mat khau');
      await tapButton(tester, WebAccount.deleteConfirm);
      expect(auth.hasUser(_email), isTrue);
      expect(find.text(AppStrings.accountWrongCredentials), findsOneWidget);

      await type(tester, WebAccount.deletePassword, _password);
      await tapButton(tester, WebAccount.deleteConfirm);
      expect(auth.hasUser(_email), isFalse);
      expect(friends.profiles, isEmpty);
      expect(friends.consent, isEmpty);
      expect(find.text(AppStrings.accountDeleted), findsOneWidget);
    });
  });

  testWidgets('the share name can be changed; a blank one is refused', (tester) async {
    await open(tester);
    await signIn(tester);
    await tapButton(tester, WebAccount.profileCreate);
    await type(tester, AppStrings.consentShareName, 'An');
    await type(tester, AppStrings.consentUsername, 'an.hoc');
    await tapButton(tester, WebAccount.profileSubmit);
    final saveShareName = find.widgetWithText(WebButton, WebAccount.saveName).first;
    await type(tester, AppStrings.consentShareName, '   ');
    await tester.tap(saveShareName);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.consentBadName), findsOneWidget);
    await type(tester, AppStrings.consentShareName, 'An Lê');
    await tester.tap(saveShareName);
    await tester.pumpAndSettle();
    expect(friends.profiles.values.single.shareName, 'An Lê');
  });

  group('settings', () {
    testWidgets('name, theme and reduced motion', (tester) async {
      await open(tester);
      await type(tester, WebAccount.nameField, 'An');
      await tapButton(tester, WebAccount.saveName);
      expect(find.text(WebAccount.nameSaved), findsOneWidget);
      expect(ProfileRepository().profile?.displayName, 'An');

      await tester.tap(find.text(WebAccount.themes[2]));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(webThemeModeProvider), ThemeMode.dark);

      await tester.tap(find.text(WebAccount.reduceMotion));
      await tester.pumpAndSettle();
      final context = tester.element(find.text(WebAccount.reduceMotion));
      expect(MediaQuery.disableAnimationsOf(context), isTrue);
      expect(WebPrefsRepository().read(WebPref.reduceMotion), isTrue);
    });

    testWidgets('with Dizzy off or blur off, nothing appears', (tester) async {
      var now = DateTime(2026, 12, 7, 9);
      final tab = FakeTab();
      await seedStudyWeek();
      await open(
        tester,
        accounts: false,
        overrides: [
          clockProvider.overrideWithValue(() => now),
          tabPresenceProvider.overrideWithValue(tab),
          screenAwakeProvider.overrideWithValue((_) async {}),
        ],
      );
      await tester.tap(find.text(WebAccount.overlay));
      await tester.tap(find.text(WebAccount.blur));
      await tester.pumpAndSettle();
      final session = containerOf(tester).read(focusSessionProvider.notifier);
      session.start(habit: HabitRepository().getById('h1')!, minutes: 25);
      await tester.pump();

      tab.blur();
      now = now.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 30));
      expect(tab.title, isNull);
      tab.focus();
      tab.hide();
      now = now.add(const Duration(minutes: 2));
      tab.show();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Bạn đi mất'), findsNothing);
      expect(containerOf(tester).read(focusSessionProvider).totalAway, const Duration(minutes: 2));
      session.reset();
    });
  });

  group('keyboard', () {
    testWidgets('sign-in from the settings page: Tab, type, Enter; Escape goes back', (
      tester,
    ) async {
      auth.addUser(_email, _password);
      await open(tester);
      await tabTo(tester, AppStrings.accountSignIn);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(focusedLabel(), AppStrings.accountEmail, reason: 'the first field has the focus');
      await press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text(WebAccount.guestIntro), findsOneWidget);

      await go(tester, WebRoutes.signIn);
      tester.testTextInput.enterText(_email);
      await tester.pump();
      await tabTo(tester, AppStrings.accountPassword);
      tester.testTextInput.enterText(_password);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(auth.currentUser?.email, _email);
    });

    testWidgets('sign-up: both age answers by keyboard', (tester) async {
      await open(tester, route: WebRoutes.signUp);
      await tabTo(tester, WebAccount.ageYes);
      await press(tester, LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(focusedLabel(), AppStrings.accountEmail);
    });

    testWidgets('the dialogs close with Escape and the focus returns', (tester) async {
      await open(tester);
      await signIn(tester);
      for (final label in [AppStrings.accountSignOut, AppStrings.accountDelete]) {
        await tabTo(tester, label);
        await press(tester, LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(focusedLabel(), label);
      }
    });

    testWidgets('a switch flips with Space and Enter and keeps the focus', (tester) async {
      await open(tester, accounts: false);
      await tabTo(tester, WebAccount.reduceMotion);
      await press(tester, LogicalKeyboardKey.space);
      expect(WebPrefsRepository().read(WebPref.reduceMotion), isTrue);
      await press(tester, LogicalKeyboardKey.enter);
      expect(WebPrefsRepository().read(WebPref.reduceMotion), isFalse);
      expect(focusedLabel(), WebAccount.reduceMotion);
    });
  });
}
