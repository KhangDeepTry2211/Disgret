// 5.4 Sổ theo dõi (spec 038 phase 9): the feeling that is never lost, leave days, its own address,
// ticking today and yesterday, earlier months, the daily goal and the table of the gaps.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/date_utils.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/habit_log.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/web_account_strings.dart';
import 'package:focus_app/l10n/web_core_strings.dart';
import 'package:focus_app/l10n/web_strings.dart';
import 'package:focus_app/providers/app_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_pill_nav.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';
import 'web_test_helpers.dart';

/// A Wednesday in the middle of a month.
final DateTime _now = DateTime(2026, 12, 9, 10);

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));

  Future<void> go(WidgetTester tester, String route) async {
    container(tester).read(webRouterProvider).go(route);
    await wait(tester);
  }

  String address(WidgetTester tester) =>
      container(tester).read(webRouterProvider).routerDelegate.currentConfiguration.uri.path;

  Future<void> open(WidgetTester tester, [String route = WebRoutes.today]) async {
    await pumpWeb(
      tester,
      size: const Size(1440, 1200),
      overrides: [clockProvider.overrideWithValue(() => _now)],
    );
    await go(tester, route);
  }

  /// Closes the tab and opens the app again over the same stored data.
  Future<void> reload(WidgetTester tester, [String route = WebRoutes.focus]) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await open(tester, route);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.tap(finder.first);
    await wait(tester);
  }

  Finder button(String label) => find.widgetWithText(WebButton, label);

  Future<void> openTab(WidgetTester tester, String label) => tap(
    tester,
    find.descendant(of: find.byType(WebPillNav), matching: find.bySemanticsLabel(label)),
  );

  Future<void> finishSession(WidgetTester tester) async {
    await seedStudyWeek(now: _now);
    await Hive.box<dynamic>('sessions').clear();
    await open(tester, WebRoutes.focus);
    await tap(tester, button(WebCore.focusStart));
    await tap(tester, button(WebCore.focusFinish));
  }

  bool chosen(WidgetTester tester, String feeling) => tester
      .widgetList<Semantics>(find.byType(Semantics))
      .any((s) => s.properties.label == feeling && s.properties.selected == true);

  String noteShown(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  ({int? rating, String note}) stored() {
    final session = SessionRepository().getAll().single;
    return (rating: session.selfRating, note: session.note);
  }

  group('the feeling is never lost', () {
    const good = 'Tốt';
    const words = 'Làm được hai bài';

    Future<void> answer(WidgetTester tester) async {
      await tap(tester, find.text(good));
      await tester.enterText(find.byType(TextField), words);
      await tester.pump();
    }

    testWidgets('a saved session never offers to save again, from any tab', (tester) async {
      await finishSession(tester);
      await answer(tester);
      await tap(tester, button(WebCore.focusSave));
      expect(stored(), (rating: 4, note: words));

      await openTab(tester, WebStrings.tabStats);
      await openTab(tester, WebStrings.tabFocus);
      expect(button(WebCore.focusSave), findsNothing);
      expect(button(WebCore.focusSaveFeeling), findsNothing);
      expect(find.text(WebCore.focusSaved), findsOneWidget);
      expect(chosen(tester, good), isTrue);
      expect(noteShown(tester), words);

      // Saving again with nothing keeps both.
      await container(tester).read(focusSessionProvider.notifier).save();
      expect(stored(), (rating: 4, note: words));
    });

    testWidgets('a saved session is gone after a reload, with its answer kept', (tester) async {
      await finishSession(tester);
      await answer(tester);
      await tap(tester, button(WebCore.focusSave));
      await reload(tester);
      expect(button(WebCore.focusSave), findsNothing);
      expect(button(WebCore.focusStart), findsOneWidget);
      expect(stored(), (rating: 4, note: words));
    });

    testWidgets('an answer not saved yet survives another tab', (tester) async {
      await finishSession(tester);
      await answer(tester);
      await openTab(tester, WebStrings.tabStats);
      await openTab(tester, WebStrings.tabFocus);
      expect(chosen(tester, good), isTrue);
      expect(noteShown(tester), words);
      await tap(tester, button(WebCore.focusSave));
      expect(stored(), (rating: 4, note: words));
    });

    testWidgets('an answer not saved yet is stored by a reload', (tester) async {
      await finishSession(tester);
      await answer(tester);
      await reload(tester);
      expect(stored(), (rating: 4, note: words));
      // The session is stored already: never "Lưu phiên".
      expect(button(WebCore.focusSave), findsNothing);
      expect(button(WebCore.focusSaveFeeling), findsOneWidget);
      expect(chosen(tester, good), isTrue);
      expect(noteShown(tester), words);
      await tap(tester, button(WebCore.focusSaveFeeling));
      expect(stored(), (rating: 4, note: words));
    });

    testWidgets('a session saved by a reload can still be answered, once', (tester) async {
      await finishSession(tester);
      await reload(tester);
      expect(button(WebCore.focusSave), findsNothing);
      expect(
        tester.widget<WebButton>(button(WebCore.focusSaveFeeling)).onPressed,
        isNull,
        reason: 'nothing chosen yet',
      );
      await answer(tester);
      await tap(tester, button(WebCore.focusSaveFeeling));
      expect(stored(), (rating: 4, note: words));
      expect(button(WebCore.focusSaveFeeling), findsNothing);
      expect(find.text(WebCore.focusSaved), findsOneWidget);
    });

    testWidgets('the done screen leads to Sổ theo dõi', (tester) async {
      await finishSession(tester);
      expect(button(WebCore.notebookLink), findsNothing, reason: 'nothing stored yet');
      await tap(tester, button(WebCore.focusSave));
      await tap(tester, button(WebCore.notebookLink));
      expect(address(tester), WebRoutes.notebook);
    });
  });

  group('its own address', () {
    testWidgets('Trang chủ links to it and the tab comes back to it', (tester) async {
      await open(tester);
      await tap(tester, button(WebCore.notebookLink));
      expect(address(tester), WebRoutes.notebook);
      await openTab(tester, WebStrings.tabToday);
      await openTab(tester, WebStrings.tabStats);
      expect(address(tester), WebRoutes.notebook);

      await tap(tester, find.text(WebCore.statsSegments[1]));
      expect(address(tester), WebRoutes.stats);
      await openTab(tester, WebStrings.tabToday);
      await openTab(tester, WebStrings.tabStats);
      expect(address(tester), WebRoutes.stats);
      expect(find.text(WebCore.statsEyebrowTerm), findsOneWidget);
    });
  });

  group('the grid', () {
    Future<void> habit() => HabitRepository().save(
      Habit(
        id: 'h',
        goalId: 'g',
        name: 'Toán',
        minMinutesPerDay: 25,
        startDate: DateTime(2026, 11, 20),
      ),
    );

    Future<void> log(DateTime day, HabitLogSource source, {int minutes = 25}) =>
        HabitLogRepository().save(
          HabitLog(
            id: '${source.name}_h_${dateKey(day)}',
            habitId: 'h',
            date: day,
            source: source,
            minutes: minutes,
          ),
        );

    Finder cell(int day, String state, {int month = 12}) =>
        find.bySemanticsLabel(WebCore.cell('Toán', '$day/$month', state));

    testWidgets('today and yesterday take a tick and give it back', (tester) async {
      await habit();
      await open(tester, WebRoutes.notebook);
      await tap(tester, cell(9, WebCore.cellPending));
      await tap(tester, cell(8, WebCore.cellMissed));
      expect(HabitLogRepository().getAll(), hasLength(2));
      expect(find.text('2/9'), findsOneWidget);
      await tap(tester, cell(8, WebCore.cellDone));
      expect(find.text('1/9'), findsOneWidget);
    });

    testWidgets('older days are read-only and say why', (tester) async {
      await habit();
      await open(tester, WebRoutes.notebook);
      await tap(tester, cell(7, WebCore.cellMissed));
      expect(HabitLogRepository().getAll(), isEmpty);
      expect(find.byTooltip(WebCore.lockedOld), findsNWidgets(7));
    });

    testWidgets('a day done by Focus minutes cannot be unticked', (tester) async {
      await habit();
      await log(DateTime(2026, 12, 9), HabitLogSource.focus);
      await open(tester, WebRoutes.notebook);
      expect(find.byTooltip(WebCore.lockedFocus), findsOneWidget);
    });

    testWidgets('a leave day has its own mark and does not count', (tester) async {
      await habit();
      await log(DateTime(2026, 12, 8), HabitLogSource.freeze, minutes: 0);
      await open(tester, WebRoutes.notebook);
      expect(cell(8, WebCore.cellRest), findsOneWidget);
      expect(find.text(WebCore.legendRest), findsOneWidget);
      expect(find.text('0/8'), findsOneWidget, reason: 'nine days, one of them on leave');
      expect(find.byTooltip(WebCore.lockedRest), findsOneWidget);
    });

    testWidgets('earlier months by button and by arrow key', (tester) async {
      await habit();
      await open(tester, WebRoutes.notebook);
      WebButton step(String label) => tester.widget<WebButton>(button(label));
      expect(find.text(WebCore.notebookMonth(12, 2026)), findsOneWidget);
      expect(step(WebCore.monthNext).onPressed, isNull);

      await tap(tester, button(WebCore.monthPrevious));
      // The month above the grid and the line above the title.
      expect(find.text(WebCore.notebookMonth(11, 2026)), findsNWidgets(2));
      expect(find.text('0/11'), findsOneWidget, reason: 'from the 20th to the 30th');
      expect(step(WebCore.monthPrevious).onPressed, isNull);

      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(find.text(WebCore.notebookMonth(12, 2026)), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.text(WebCore.notebookMonth(11, 2026)), findsNWidgets(2));
    });

    testWidgets('the chart aims at the daily goal of the setup, else 60', (tester) async {
      await seedStudyWeek(now: _now);
      await open(tester, WebRoutes.notebook);
      expect(find.text(WebCore.minutesChartSub(12, 0, 9)), findsOneWidget);
      await ProfileRepository().saveDailyMinutesGoal(25);
      await reload(tester, WebRoutes.notebook);
      // 20, 23, 26, 29, 32 and 35 minutes on six days.
      expect(find.text(WebCore.minutesChartSub(12, 4, 9)), findsOneWidget);
    });

    testWidgets('Cài đặt edits the goal; a bad number is refused', (tester) async {
      await seedStudyWeek(now: _now);
      await open(tester, WebRoutes.settings);
      final field = find.widgetWithText(TextField, WebAccount.minutesField);
      expect(tester.widget<TextField>(field).controller!.text, '60');

      await tester.ensureVisible(field);
      await tester.enterText(field, '2000');
      await tap(tester, find.text(WebAccount.saveMinutes));
      expect(find.text(WebAccount.minutesInvalid), findsOneWidget);
      expect(ProfileRepository().dailyMinutesGoal, isNull);

      await tester.enterText(field, '25');
      await tap(tester, find.text(WebAccount.saveMinutes));
      expect(find.text(WebAccount.minutesSaved), findsOneWidget);
      expect(ProfileRepository().dailyMinutesGoal, 25);

      await reload(tester, WebRoutes.notebook);
      expect(find.text(WebCore.minutesChartSub(12, 4, 9)), findsOneWidget);
    });

    testWidgets('a narrow window keeps the names in place and opens at today', (tester) async {
      await seedStudyWeek(now: _now);
      await pumpWeb(
        tester,
        size: const Size(420, 900),
        overrides: [clockProvider.overrideWithValue(() => _now)],
      );
      await go(tester, WebRoutes.notebook);
      await tester.pumpAndSettle();

      final names = find.byKey(const ValueKey('notebook-names'));
      final days = find.byKey(const ValueKey('notebook-days'));
      await tester.ensureVisible(days);
      await tester.pumpAndSettle();
      final scroll = tester.widget<SingleChildScrollView>(days).controller!;
      expect(scroll.offset, greaterThan(0));

      // Today's number is inside the scrolled area; the first of the month is not.
      final area = tester.getRect(days);
      Rect head(int day) =>
          tester.getRect(find.descendant(of: days, matching: find.text('$day')).first);
      expect(head(_now.day).left, greaterThanOrEqualTo(area.left));
      expect(head(_now.day).right, lessThanOrEqualTo(area.right));
      expect(head(1).right, lessThan(area.left));

      final before = tester.getRect(names);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getRect(names), before);
      expect(head(1).left, greaterThanOrEqualTo(area.left));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the feeling table says why a day is empty', (tester) async {
      await seedStudyWeek(now: _now);
      await open(tester, WebRoutes.notebook);
      await tap(tester, find.text(WebCore.viewTable).last);
      expect(find.text(WebCore.feelingGaps), findsOneWidget);
      expect(find.text(WebCore.noSession), findsNWidgets(3));
    });
  });
}
