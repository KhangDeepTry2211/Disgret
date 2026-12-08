// Helpers of the web tests (spec 038).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/web/shell/web_pill_nav.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:material_ui/material_ui.dart';

import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/habit_log.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/habit_log_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';

import 'package:focus_app/data/repositories/event_repository.dart';
import 'package:focus_app/data/repositories/focus_session_store.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/data/web_away_log.dart';
import 'package:focus_app/web/data/web_onboarding.dart';
import 'package:focus_app/providers/focus_session_provider.dart';

import 'package:focus_app/data/models/term.dart';
import 'package:focus_app/data/repositories/term_repository.dart';

import '../test_helpers.dart';

const Size desktop = Size(1440, 900);
const Size narrow = Size(800, 900);

/// Opens the web app at [size]. Looping animations are off unless [still] is false.
Future<void> pumpWeb(
  WidgetTester tester, {
  Size size = desktop,
  bool still = true,
  Brightness? platformBrightness,
  List<Override> overrides = const [],
  bool firstRun = false,
}) async {
  // Most tests are about a browser that is past the first run (spec 038 phase 8): skipped, and the
  // reminder of Trang chủ closed.
  if (!firstRun) {
    await WebOnboardingRepository().setSkipped();
    await WebOnboardingRepository().hideCard();
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The web is a pointer-and-keyboard platform; the test host would otherwise start in touch mode.
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
  if (still) stillAnimations(tester);
  if (platformBrightness != null) {
    tester.platformDispatcher.platformBrightnessTestValue = platformBrightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }
  await tester.pumpWidget(
    ProviderScope(
      // As in a browser: the running session is kept across a reload.
      overrides: [
        focusSessionStoreProvider.overrideWithValue(FocusSessionStore()),
        awayLogProvider.overrideWithValue(WebAwayLog(EventRepository())),
        ...overrides,
      ],
      child: const DisGretWebApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// The opacity the name of a nav tab is drawn with (0 hidden, 1 open).
double navLabelOpacity(WidgetTester tester, String label) {
  final inNav = find.descendant(of: find.byType(WebNavItem), matching: find.text(label));
  final opacity = tester.widget<Opacity>(
    find.ancestor(of: inNav, matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

/// Moves the keyboard focus [times] steps forward.
Future<void> tabKey(WidgetTester tester, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
}

/// A goal, three habits and a week of sessions, so the screens have something to show.
Future<void> seedStudyWeek({DateTime? now}) async {
  final today = now ?? DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  await GoalRepository().save(const Goal(id: 'g1', title: 'Học tập', reason: 'Thi cuối kỳ'));
  final names = ['Ôn Toán', 'Đọc sách', 'Từ vựng'];
  for (var i = 0; i < names.length; i++) {
    await HabitRepository().save(
      Habit(
        id: 'h$i',
        goalId: 'g1',
        name: names[i],
        minMinutesPerDay: 25,
        sortOrder: i,
        startDate: day.subtract(const Duration(days: 20)),
      ),
    );
  }
  for (var i = 0; i < 6; i++) {
    final start = day.subtract(Duration(days: i)).add(Duration(hours: 8 + (i % 3) * 5));
    await SessionRepository().save(
      Session(
        id: 's$i',
        habitId: 'h${i % 3}',
        start: start,
        end: start.add(const Duration(minutes: 30)),
        plannedMinutes: 30,
        focusedSeconds: (20 + i * 3) * 60,
        distractionCount: i % 3,
        awaySeconds: (i % 3) * 90,
        selfRating: 3 + i % 3,
      ),
    );
    // The away log of those sessions: one entry for each absence.
    final log = WebAwayLog(EventRepository());
    for (var n = 0; n < i % 3; n++) {
      final left = start.add(Duration(minutes: 5 + n * 8));
      await log.record(sessionId: 's$i', leftAt: left, away: const Duration(seconds: 90));
      await log.choose(WebAwayLog.idFor('s$i', left), n == 1 ? AwayAction.reel : AwayAction.study);
    }
  }
}

/// Six tasks from the middle of November to 6 December 2026, as on board WebNotebook: ticks,
/// misses, two leave days, a task not done today, and days studied with and without a feeling.
Future<void> seedNotebook() async {
  await GoalRepository().save(const Goal(id: 'g1', title: 'Học tập', reason: 'Thi cuối kỳ'));
  // 1 to 6 December per task: v ticked, x missed, p leave, . nothing yet.
  const tasks = {
    'Đọc giáo trình CSC10003': 'vvvxvv',
    'Bài tập Đại số tuyến tính': 'vvvvvv',
    'Ôn từ vựng tiếng Anh': 'vxvvpv',
    'Ôn Toán rời rạc': 'xvvvv.',
    'Viết báo cáo nhóm': 'vvvxx.',
    'Không mở app giải trí khi học': 'vxpvvv',
  };
  var index = 0;
  for (final MapEntry(key: name, value: week) in tasks.entries) {
    final id = 'h$index';
    await HabitRepository().save(
      Habit(
        id: id,
        goalId: 'g1',
        name: name,
        minMinutesPerDay: 90,
        sortOrder: index,
        startDate: DateTime(2026, 11, 16),
      ),
    );
    final days = [
      for (var d = 16; d <= 30; d++)
        (DateTime(2026, 11, d), (d + index) % 5 == 0 ? 'x' : (d == 25 ? 'p' : 'v')),
      for (var d = 1; d <= 6; d++) (DateTime(2026, 12, d), week[d - 1]),
    ];
    for (final (day, mark) in days) {
      if (mark != 'v' && mark != 'p') continue;
      final source = mark == 'p' ? HabitLogSource.freeze : HabitLogSource.manual;
      await HabitLogRepository().save(
        HabitLog(
          id: HabitLogRepository.markLogId(source, id, day),
          habitId: id,
          date: day,
          source: source,
          minutes: mark == 'p' ? 0 : 90,
        ),
      );
    }
    index++;
  }
  // (day, minutes, feeling, times left)
  final sessions = [
    (DateTime(2026, 11, 17), 45, 4, 0),
    (DateTime(2026, 11, 18), 70, 3, 1),
    (DateTime(2026, 11, 23), 95, 5, 0),
    (DateTime(2026, 11, 24), 30, null, 2),
    (DateTime(2026, 11, 27), 55, 2, 3),
    (DateTime(2026, 12, 1), 35, 3, 0),
    (DateTime(2026, 12, 2), 55, 4, 1),
    // No feeling on the 3rd: the line breaks there.
    (DateTime(2026, 12, 3), 70, null, 0),
    (DateTime(2026, 12, 4), 60, 2, 4),
    (DateTime(2026, 12, 5), 85, 5, 0),
    (DateTime(2026, 12, 6), 40, 4, 1),
  ];
  for (final (i, (day, minutes, rating, left)) in sessions.indexed) {
    final start = day.add(const Duration(hours: 8));
    await SessionRepository().save(
      Session(
        id: 'n$i',
        habitId: 'h0',
        start: start,
        end: start.add(Duration(minutes: minutes)),
        plannedMinutes: minutes,
        focusedSeconds: minutes * 60,
        distractionCount: left,
        selfRating: rating,
      ),
    );
  }
}

/// The screen-reader name of what has the keyboard focus (the label of a field for a text field).
String focusedLabel() {
  final context = FocusManager.instance.primaryFocus?.context;
  var label = '';
  context?.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Semantics && widget.properties.label != null) {
      label = widget.properties.label!;
      return false;
    }
    if (widget is TextField) {
      label = widget.decoration?.labelText ?? '';
      return false;
    }
    return true;
  });
  return label;
}

/// Presses Tab until the control named [label] has the focus; fails when Tab never gets there.
Future<void> tabTo(WidgetTester tester, String label) async {
  for (var i = 0; i < 60; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    if (focusedLabel() == label) return;
  }
  fail('Tab never reached "$label"');
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// A term whose midterm date has passed, so the midterm score can be entered.
Future<void> seedTerm({DateTime? now}) async {
  final today = now ?? DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  await TermRepository().save(
    Term(
      id: 't1',
      level: StudyLevel.university,
      createdAt: day.subtract(const Duration(days: 60)),
      start: day.subtract(const Duration(days: 60)),
      end: day.add(const Duration(days: 60)),
      midtermDate: day.subtract(const Duration(days: 3)),
      finalDate: day.add(const Duration(days: 50)),
      subjects: const [
        Subject(id: 'm', name: 'Toán rời rạc', previous: 70, target: 85, habitId: 'h0'),
        Subject(id: 'e', name: 'Tiếng Anh', previous: 65, target: 80, habitId: 'h2'),
      ],
    ),
  );
}

/// A browser tab the tests hide and show.
class FakeTab implements TabPresence {
  void Function(bool)? onChange;
  String? title;
  final List<String> notes = [];
  int asked = 0;
  NotifyPermission permission = NotifyPermission.ask;
  NotifyPermission answer = NotifyPermission.granted;

  void Function(bool)? onFocus;
  void blur() => onFocus!(false);
  void focus() => onFocus!(true);
  void hide() => onChange!(false);
  void show() => onChange!(true);

  @override
  void watch(void Function(bool visible) onVisible, {void Function(bool focused)? onFocus}) {
    onChange = onVisible;
    this.onFocus = onFocus;
  }

  @override
  void showAway(String title) => this.title = title;

  @override
  void showHere() => title = null;

  @override
  NotifyPermission get notifyPermission => permission;

  @override
  Future<NotifyPermission> requestNotifyPermission() async {
    asked++;
    return permission = answer;
  }

  @override
  void notify(String title, String body) => notes.add(title);

  @override
  void closeNotification() {}

  @override
  void dispose() {}
}
