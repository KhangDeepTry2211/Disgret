// 5.1 First run on the web (spec 038 phase 8, FR-071 to FR-080): the flow, resume, skip, the
// reminder of Trang chủ, doing it again, and the keyboard. With fakes: no Firebase, no network.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/hive_boxes.dart';
import 'package:focus_app/data/models/reel_preferences.dart';
import 'package:focus_app/data/motivation_quiz.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/sync_journal.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/l10n/web_onboarding_strings.dart';
import 'package:focus_app/web/data/web_onboarding.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import 'web_test_helpers.dart';

typedef _S = WebOnboardingStrings;

/// A tall window: every answer is on screen, so a tap needs no scrolling.
const Size _tall = Size(1440, 1200);

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  /// Opens the app as a browser that has not been through the setup.
  Future<void> open(
    WidgetTester tester, {
    Size size = _tall,
    bool still = true,
    List<Override> overrides = const [],
  }) async {
    await pumpWeb(tester, size: size, still: still, overrides: overrides, firstRun: true);
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Closes the tab and opens the app again over the same stored data.
  Future<void> reload(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await open(tester);
  }

  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(WebButton, label).first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await wait(tester);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.tap(find.text(text).first);
    await wait(tester);
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextField, label), text);
    await tester.pump();
  }

  Future<void> go(WidgetTester tester, String route) async {
    final app = tester.element(find.byType(DisGretWebApp));
    ProviderScope.containerOf(app).read(webRouterProvider).go(route);
    await wait(tester);
  }

  Future<void> fillGoal(WidgetTester tester) async {
    await type(tester, _S.goalName, 'Qua môn Giải tích');
    await type(tester, _S.goalReason, 'Giữ học bổng');
    await type(tester, _S.habit, 'Làm 5 bài tập');
  }

  /// From question 1 to the reel length page, saying "not sure" to all.
  Future<void> skipQuestions(WidgetTester tester) async {
    for (final question in coreQuestions) {
      await tapButton(tester, question.skipText);
    }
  }

  group('the flow', () {
    testWidgets('a new browser is offered the setup, and finishing saves it', (tester) async {
      await open(tester);
      expect(find.text(_S.welcomeTitle), findsOneWidget);
      await type(tester, _S.nameLabel, 'Linh');
      await tapButton(tester, _S.start);

      await tapButton(tester, _S.next);
      expect(find.text(_S.needGoal), findsOneWidget);
      await fillGoal(tester);
      await tapText(tester, _S.minutesChoice(45));
      await tapButton(tester, _S.next);

      final first = coreQuestions.first;
      expect(find.text(first.text), findsOneWidget);
      await tapText(tester, first.answers[1].text);
      expect(find.text(coreQuestions[1].text), findsOneWidget);
      for (final question in coreQuestions.skip(1)) {
        await tapButton(tester, question.skipText);
      }
      expect(find.text(AppStrings.reelLengthQuestion), findsOneWidget);
      await tapText(tester, AppStrings.reelSeconds(60));
      await tapButton(tester, _S.next);

      expect(find.text(_S.planTitle), findsOneWidget);
      expect(find.text('Làm 5 bài tập'), findsOneWidget);
      expect(GoalRepository().getAll(), isEmpty, reason: 'nothing saved before the last button');
      expect(ProfileRepository().isOnboardingDone, isFalse);

      await tapButton(tester, _S.finish);
      final profile = ProfileRepository().profile!;
      expect(ProfileRepository().isOnboardingDone, isTrue);
      expect(profile.displayName, 'Linh');
      expect(profile.preferredReelLength, 60);
      expect(profile.quizAnswers[first.id], [first.answers[1].id]);
      expect(
        profile.motivationTypes,
        ReelPreferences.fromAnswers(profile.quizAnswers).motivationTypes,
      );
      expect(GoalRepository().getAll().single.title, 'Qua môn Giải tích');
      expect(HabitRepository().getAll().single.minMinutesPerDay, 45);
      expect(find.text('Làm 5 bài tập'), findsWidgets);
      expect(find.text(_S.card), findsNothing);
      expect(WebOnboardingRepository().draft, isNull);

      await reload(tester);
      expect(find.text(_S.welcomeTitle), findsNothing);
    });

    testWidgets('"Để sau" on the goal page saves no goal', (tester) async {
      await open(tester);
      await tapButton(tester, _S.start);
      await fillGoal(tester);
      await tapButton(tester, _S.later);
      await skipQuestions(tester);
      await tapButton(tester, _S.next);
      expect(find.text(_S.planNone), findsOneWidget);
      await tapButton(tester, _S.finish);
      expect(GoalRepository().getAll(), isEmpty);
      expect(ProfileRepository().isOnboardingDone, isTrue);
    });

    testWidgets('one choice holds a moment, then moves on', (tester) async {
      await open(tester, still: false);
      await tapButton(tester, _S.start);
      await tapButton(tester, _S.later);
      final first = coreQuestions.first;
      await tester.tap(find.text(first.answers.first.text));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(first.text), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(coreQuestions[1].text), findsOneWidget);
    });

    testWidgets('with reduced motion the next question is there at once', (tester) async {
      await open(tester);
      await tapButton(tester, _S.start);
      await tapButton(tester, _S.later);
      await tester.tap(find.text(coreQuestions.first.answers.first.text));
      await tester.pump();
      expect(find.text(coreQuestions[1].text), findsOneWidget);
    });

    testWidgets('a narrow window shows every step without overflowing', (tester) async {
      await open(tester, size: const Size(420, 900));
      await tapButton(tester, _S.start);
      await fillGoal(tester);
      await tapButton(tester, _S.next);
      await skipQuestions(tester);
      await tapButton(tester, _S.next);
      expect(find.text(_S.planTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('resume', () {
    testWidgets('a reload comes back to the same step with the answers', (tester) async {
      await open(tester);
      await type(tester, _S.nameLabel, 'Linh');
      await tapButton(tester, _S.start);
      await fillGoal(tester);
      await tapButton(tester, _S.next);
      await tapText(tester, coreQuestions.first.answers.first.text);

      await reload(tester);
      expect(find.text(coreQuestions[1].text), findsOneWidget);
      final draft = WebOnboardingRepository().draft!;
      expect(draft.name, 'Linh');
      expect(draft.habit, 'Làm 5 bài tập');
      expect(draft.answers[coreQuestions.first.id], [coreQuestions.first.answers.first.id]);
      await tapButton(tester, _S.back);
      await tapButton(tester, _S.back);
      expect(find.widgetWithText(TextField, _S.habit), findsOneWidget);
      expect(find.text('Làm 5 bài tập'), findsOneWidget);
    });

    testWidgets('the unfinished answers are not synced', (tester) async {
      await open(tester);
      await type(tester, _S.nameLabel, 'Linh');
      await tapButton(tester, _S.skip);
      await WebOnboardingRepository().hideCard();
      expect(WebOnboardingRepository().draft, isNotNull);
      expect(SyncJournal.shared.pending(), isEmpty);
    });

    test('a damaged draft falls back to the defaults', () async {
      await Hive.box<dynamic>(HiveBoxes.profile).put('web_onboarding_draft', {
        'step': 3,
        'minutes': 'x',
        'startTime': '7h',
        'answers': 'none',
      });
      final draft = WebOnboardingRepository().draft!;
      expect(draft.step, '');
      expect(draft.minutes, 25);
      expect(draft.startTime, matches(r'^\d\d:\d\d$'));
      expect(draft.answers, isEmpty);
    });
  });

  group('skip and the reminder of Trang chủ', () {
    testWidgets('skipping saves nothing and is not asked again', (tester) async {
      await open(tester);
      await tapButton(tester, _S.skip);
      expect(find.text(_S.card), findsOneWidget);
      expect(ProfileRepository().isOnboardingDone, isFalse);
      await reload(tester);
      expect(find.text(_S.welcomeTitle), findsNothing);
      expect(find.text(_S.card), findsOneWidget);
    });

    testWidgets('"Làm tiếp" on the card returns to the step left', (tester) async {
      await open(tester);
      await tapButton(tester, _S.start);
      await tapButton(tester, _S.later);
      await tapButton(tester, _S.skip);
      await tapButton(tester, _S.continueSetup);
      expect(find.text(coreQuestions.first.text), findsOneWidget);
    });

    testWidgets('a closed card stays closed until Cài đặt opens the setup', (tester) async {
      await open(tester);
      await tapButton(tester, _S.skip);
      await tester.tap(find.bySemanticsLabel(_S.cardClose));
      await wait(tester);
      expect(find.text(_S.card), findsNothing);
      await reload(tester);
      expect(find.text(_S.card), findsNothing);

      await go(tester, WebRoutes.settings);
      await tapButton(tester, _S.continueSetup);
      await tapButton(tester, _S.skip);
      expect(find.text(_S.card), findsOneWidget);
    });
  });

  group('doing it again from Cài đặt', () {
    Future<void> finishOnce(WidgetTester tester) async {
      await open(tester);
      await type(tester, _S.nameLabel, 'Linh');
      await tapButton(tester, _S.start);
      await fillGoal(tester);
      await tapButton(tester, _S.next);
      await tapText(tester, coreQuestions.first.answers.first.text);
      for (final question in coreQuestions.skip(1)) {
        await tapButton(tester, question.skipText);
      }
      await tapButton(tester, _S.next);
      await tapButton(tester, _S.finish);
      await go(tester, WebRoutes.settings);
      await tapButton(tester, _S.redoSetup);
    }

    testWidgets('it starts from the saved answers and has no goal page', (tester) async {
      await finishOnce(tester);
      expect(find.widgetWithText(TextField, 'Linh'), findsOneWidget);
      await tapButton(tester, _S.start);
      expect(find.text(coreQuestions.first.text), findsOneWidget);
    });

    testWidgets('closing half-way changes nothing', (tester) async {
      await finishOnce(tester);
      final before = ProfileRepository().profile!.quizAnswers[coreQuestions.first.id];
      await type(tester, _S.nameLabel, 'Khác');
      await tapButton(tester, _S.start);
      await tapText(tester, coreQuestions.first.answers.last.text);
      await tapButton(tester, _S.close);
      expect(find.text(_S.settingsTitle), findsOneWidget);
      expect(ProfileRepository().profile!.displayName, 'Linh');
      expect(ProfileRepository().profile!.quizAnswers[coreQuestions.first.id], before);
      expect(WebOnboardingRepository().draft, isNull);
      expect(GoalRepository().getAll(), hasLength(1));
    });
  });

  group('keyboard', () {
    testWidgets('a question opens on its heading; Tab then reaches the first answer', (
      tester,
    ) async {
      await open(tester);
      await tapButton(tester, _S.start);
      await tapButton(tester, _S.later);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'step heading');
      await tabKey(tester);
      expect(focusedLabel(), startsWith(coreQuestions.first.answers.first.text));
    });

    testWidgets('Escape goes back one step', (tester) async {
      await open(tester);
      await tapButton(tester, _S.start);
      await tapButton(tester, _S.later);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text(_S.goalTitle), findsOneWidget);
    });

    testWidgets('the time picker opens in the hour field and Escape keeps the time', (
      tester,
    ) async {
      await open(tester);
      await tapButton(tester, _S.start);
      final time = WebOnboardingDraft().startTime;
      await tapButton(tester, '${_S.time} $time');
      await tester.pumpAndSettle();
      final field = FocusManager.instance.primaryFocus?.context;
      expect(field?.findAncestorWidgetOfExactType<TextField>(), isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(find.text('${_S.time} $time'), findsOneWidget);
    });
  });

  testWidgets('Enter in the time picker confirms what was typed', (tester) async {
    await open(tester);
    await tapButton(tester, _S.start);
    await tapButton(tester, '${_S.time} ${WebOnboardingDraft().startTime}');
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '19');
    await tester.enterText(fields.at(1), '30');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsNothing);
    expect(find.text('${_S.time} 19:30'), findsOneWidget);
  });

  testWidgets('the welcome step offers sign-in to someone with an account', (tester) async {
    await open(
      tester,
      overrides: accountOverrides(
        FakeAuthService(),
        InMemoryRemoteStore(),
        friends: FakeFriendsBackend(),
      ),
    );
    await tapButton(tester, AppStrings.accountHaveAccount);
    expect(find.widgetWithText(TextField, AppStrings.accountEmail), findsOneWidget);
  });
}
