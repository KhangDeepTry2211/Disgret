// 5.4 The six core web screens on local data (spec 038 phase 2): main paths, empty states.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/l10n/web_core_strings.dart';
import 'package:focus_app/web/shell/web_shell.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/widgets/web_controls.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  Future<void> open(WidgetTester tester, String route) async {
    await pumpWeb(tester);
    GoRouter.of(tester.element(find.byType(WebShell))).go(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('Today', () {
    testWidgets('empty day says so and offers the first task', (tester) async {
      await open(tester, WebRoutes.today);
      expect(find.text(WebCore.emptyTodayTitle), findsOneWidget);
      expect(find.text(WebCore.addTask), findsOneWidget);
    });

    testWidgets('ticking a task writes a log and updates the counter', (tester) async {
      await seedStudyWeek();
      await open(tester, WebRoutes.today);
      expect(find.text(WebCore.tasksCount(0, 3)), findsOneWidget);
      await tester.tap(find.byType(WebCheck).first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.tasksCount(1, 3)), findsOneWidget);
      expect(HabitLogRepository().getAll(), hasLength(1));
    });

    testWidgets('adding a task needs a name, then creates a one-time habit', (tester) async {
      await open(tester, WebRoutes.today);
      await tester.tap(find.text(WebCore.addTask));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(WebCore.addTaskSave));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.addTaskNeedName), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Viết báo cáo');
      await tester.tap(find.text(WebCore.addTaskSave));
      await tester.pump(const Duration(milliseconds: 300));
      expect(HabitRepository().getAll().map((h) => h.name), contains('Viết báo cáo'));
      expect(find.text('Viết báo cáo'), findsOneWidget);
    });
  });

  group('Focus', () {
    testWidgets('no task shows an empty state', (tester) async {
      await open(tester, WebRoutes.focus);
      expect(find.text(WebCore.focusNoTask), findsOneWidget);
    });

    testWidgets('start, pause and finish early reach the rating step', (tester) async {
      await seedStudyWeek();
      await open(tester, WebRoutes.focus);
      await tester.tap(find.text(WebCore.focusStart));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.focusPause), findsOneWidget);
      await tester.tap(find.text(WebCore.focusPause));
      await tester.pump();
      expect(find.text(WebCore.focusResume), findsOneWidget);
      await tester.tap(find.text(WebCore.focusFinish));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.focusDoneTitle), findsOneWidget);
      expect(find.text(WebCore.focusSave), findsOneWidget);
    });
  });

  group('Plan', () {
    testWidgets('shows the week and the no-term card', (tester) async {
      await seedStudyWeek();
      await open(tester, WebRoutes.plan);
      expect(find.text(WebCore.planTitle), findsWidgets);
      expect(find.text(WebCore.noTermTitle), findsOneWidget);
    });
  });

  group('Stats', () {
    testWidgets('under three sessions the remark says there is not enough data', (tester) async {
      await open(tester, WebRoutes.stats);
      expect(find.textContaining(WebCore.notEnoughData), findsWidgets);
    });

    testWidgets('segments switch to the notebook and back', (tester) async {
      await seedStudyWeek();
      await open(tester, WebRoutes.stats);
      await tester.tap(find.text(WebCore.statsSegments[2]));
      await tester.pump(const Duration(milliseconds: 300));
      // The title and the switch.
      expect(find.text(WebCore.notebookTitle), findsNWidgets(2));
      await tester.tap(find.text(WebCore.statsSegments[0]));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.statFocusTime), findsOneWidget);
    });

    testWidgets('notebook charts have a table view', (tester) async {
      await seedStudyWeek();
      await open(tester, WebRoutes.stats);
      await tester.tap(find.text(WebCore.statsSegments[2]));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.text(WebCore.viewTable).first);
      await tester.tap(find.text(WebCore.viewTable).first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(WebCore.tableMinutes), findsWidgets);
    });
  });

  group('Shop', () {
    testWidgets('shows the balance, the free sea in use and locked seas', (tester) async {
      await open(tester, WebRoutes.shop);
      expect(find.text(WebCore.shopTitle), findsWidgets);
      expect(find.text(WebCore.inUse), findsWidgets);
      expect(find.textContaining('Mở khi chuỗi'), findsWidgets);
    });

    testWidgets('how to earn pearls opens a dialog', (tester) async {
      await open(tester, WebRoutes.shop);
      await tester.tap(find.text(WebCore.shopHow));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(Dialog), findsOneWidget);
    });
  });
}
