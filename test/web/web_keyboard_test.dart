// 5.4 Keyboard pass of the core web screens (spec 038, T028 for phase 2). Every test starts from
// the loaded page and uses only keys: Tab to the nav, Enter, then Tab into the screen.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/term_repository.dart';
import 'package:focus_app/l10n/web_core_strings.dart';
import 'package:focus_app/l10n/web_strings.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  const enter = LogicalKeyboardKey.enter;
  const space = LogicalKeyboardKey.space;
  const escape = LogicalKeyboardKey.escape;

  Future<void> load(WidgetTester tester, {String? tab}) async {
    await seedStudyWeek();
    await pumpWeb(tester);
    if (tab == null) return;
    await tabTo(tester, tab);
    await press(tester, enter);
  }

  testWidgets('Today: Space ticks a task, Escape closes the add form and goes back', (
    tester,
  ) async {
    await load(tester);
    await tabTo(tester, WebCore.taskTodo('Ôn Toán'));
    await press(tester, space);
    expect(HabitLogRepository().getAll(), hasLength(1));
    expect(focusedLabel(), WebCore.taskDone('Ôn Toán'), reason: 'focus stays on the check');
    await press(tester, enter);
    expect(HabitLogRepository().getAll(), isEmpty);

    await tabTo(tester, WebCore.addTask);
    await press(tester, enter);
    expect(focusedLabel(), WebCore.addTaskName, reason: 'typing can start at once');
    await press(tester, escape);
    expect(find.byType(TextField), findsNothing);
    expect(focusedLabel(), WebCore.addTask);
  });

  testWidgets('Focus: start, pause, finish, rate and save with keys only', (tester) async {
    await load(tester, tab: WebStrings.tabFocus);
    await tabTo(tester, WebCore.minutes(45));
    await press(tester, space);
    await tabTo(tester, WebCore.focusStart);
    await press(tester, enter);
    expect(focusedLabel(), WebCore.focusPause, reason: 'focus follows the running timer');
    await press(tester, space);
    expect(focusedLabel(), WebCore.focusResume);
    await press(tester, enter);
    await tabTo(tester, WebCore.focusFinish);
    await press(tester, enter);
    expect(focusedLabel(), WebCore.feelingLabels.first, reason: 'next step: how did it feel');
    await tabTo(tester, WebCore.focusSave);
    await press(tester, enter);
    expect(find.text(WebCore.focusSaved), findsOneWidget);
    expect(focusedLabel(), WebCore.focusAgain);
  });

  testWidgets('Plan: Escape closes the add dialog and the focus returns', (tester) async {
    await load(tester, tab: WebStrings.tabPlan);
    await tabTo(tester, WebCore.planAdd);
    await press(tester, enter);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(focusedLabel(), WebCore.addTaskName);
    await press(tester, escape);
    expect(find.byType(AlertDialog), findsNothing);
    expect(focusedLabel(), WebCore.planAdd);

    await press(tester, space);
    await tester.enterText(find.byType(TextField).first, 'Nộp bài');
    await tabTo(tester, WebCore.addTaskSave);
    await press(tester, enter);
    expect(HabitRepository().getAll().map((h) => h.name), contains('Nộp bài'));
    expect(focusedLabel(), WebCore.planAdd);
  });

  testWidgets('Stats: segments and the notebook table by keyboard', (tester) async {
    await load(tester, tab: WebStrings.tabStats);
    await tabTo(tester, WebCore.statsSegments[2]);
    await press(tester, enter);
    // The title and the switch.
    expect(find.text(WebCore.notebookTitle), findsNWidgets(2));
    expect(focusedLabel(), WebCore.statsSegments[2], reason: 'focus stays on the chosen segment');
    await tabTo(tester, WebCore.viewTable);
    await press(tester, space);
    expect(find.text(WebCore.tableMinutes), findsWidgets);
    expect(focusedLabel(), WebCore.viewTable);
  });

  testWidgets('Plan: the midterm dialog closes with Escape and saves with keys', (tester) async {
    await seedTerm();
    await load(tester, tab: WebStrings.tabPlan);
    await tabTo(tester, WebCore.midtermButton);
    await press(tester, enter);
    expect(focusedLabel(), WebCore.midtermScore);
    await press(tester, escape);
    expect(find.byType(AlertDialog), findsNothing);
    expect(focusedLabel(), WebCore.midtermButton);

    await press(tester, enter);
    await tester.enterText(find.byType(TextField).first, '7,5');
    await tabTo(tester, WebCore.midtermSave);
    await press(tester, enter);
    expect(find.byType(AlertDialog), findsNothing);
    expect(TermRepository().getAll().single.subject('m')!.midScore, 75);
    expect(focusedLabel(), WebCore.midtermButton);
  });

  testWidgets('Shop: buying keeps the focus on the same entry', (tester) async {
    await load(tester);
    await tabTo(tester, 'Ngọc trai: 31, mở cửa hàng');
    await press(tester, enter);
    await tabTo(tester, WebCore.buyLabel('Nơ hồng', 20));
    await press(tester, space);
    expect(focusedLabel(), anyOf(WebCore.useLabel('Nơ hồng'), WebCore.takeOffLabel('Nơ hồng')));
    await press(tester, enter);
    expect(focusedLabel(), anyOf(WebCore.useLabel('Nơ hồng'), WebCore.takeOffLabel('Nơ hồng')));
  });

  testWidgets('Shop: Escape closes the pearl dialog and the focus returns', (tester) async {
    await load(tester);
    await tabTo(tester, 'Ngọc trai: 31, mở cửa hàng');
    await press(tester, enter);
    await tabTo(tester, WebCore.shopHow);
    await press(tester, enter);
    expect(find.byType(AlertDialog), findsOneWidget);
    await press(tester, escape);
    expect(find.byType(AlertDialog), findsNothing);
    expect(focusedLabel(), WebCore.shopHow);
  });
}
