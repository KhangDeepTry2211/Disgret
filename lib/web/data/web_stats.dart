// 5.4 Statistics of the web (spec 038 FR-011, FR-015). Pure functions over saved sessions and
// habits: every number can be recomputed from stored data, and anything resting on fewer than
// three sessions says so instead of showing a figure.
import 'dart:math' as math;

import '../../data/date_utils.dart';
import '../../data/models/session.dart';
import '../../services/term_rules.dart';
import 'web_away_log.dart';
import 'web_dates.dart';

/// Sessions needed before a ratio is shown ("Chưa đủ dữ liệu" below this).
const int webMinSessions = 3;

/// The four parts of the day of the golden-hours grid, top to bottom.
const List<StudyTime> webSlots = [
  StudyTime.morning,
  StudyTime.afternoon,
  StudyTime.evening,
  StudyTime.night,
];

String webSlotLabel(StudyTime time) => switch (time) {
  StudyTime.morning => 'Sáng',
  StudyTime.afternoon => 'Chiều',
  StudyTime.evening => 'Tối',
  StudyTime.night => 'Khuya',
};

/// "sáng", "chiều", "tối", "khuya" inside a sentence.
String webSlotWord(StudyTime time) => webSlotLabel(time).toLowerCase();

/// What the sessions of one window (a week, a term) add up to.
class WebWindowStats {
  const WebWindowStats({
    required this.sessionCount,
    required this.focusedSeconds,
    required this.plannedMinutes,
    required this.awaySeconds,
    required this.leaves,
    this.nudged = const [],
  });

  factory WebWindowStats.of(
    Iterable<Session> sessions,
    DateTime from,
    DateTime to, {
    Iterable<AwayEntry> away = const [],
  }) {
    var count = 0;
    var focused = 0;
    var planned = 0;
    var gone = 0;
    final ids = <String>{};
    for (final s in sessions) {
      final day = dateOnly(s.start);
      if (day.isBefore(dateOnly(from)) || day.isAfter(dateOnly(to))) continue;
      ids.add(s.id);
      count++;
      focused += s.focusedSeconds;
      planned += s.plannedMinutes;
      gone += s.awaySeconds;
    }
    // Absences longer than the grace period, in the sessions of this window (FR-015).
    final nudged = [
      for (final entry in away)
        if (entry.level != null && ids.contains(entry.sessionId)) entry,
    ];
    return WebWindowStats(
      sessionCount: count,
      focusedSeconds: focused,
      plannedMinutes: planned,
      awaySeconds: gone,
      leaves: nudged.length,
      nudged: nudged,
    );
  }

  final int sessionCount;
  final int focusedSeconds;
  final int plannedMinutes;
  final int awaySeconds;

  /// Absences longer than the grace period.
  final int leaves;

  /// Those absences, for what the student chose afterwards.
  final List<AwayEntry> nudged;

  int chose(AwayAction action) => nudged.where((e) => e.action == action).length;

  /// How long the student was away on average before a reminder, or null with none.
  Duration? get averageAway => nudged.isEmpty
      ? null
      : Duration(seconds: nudged.fold(0, (sum, e) => sum + e.seconds) ~/ nudged.length);

  int get totalMinutes => (focusedSeconds + awaySeconds) ~/ 60;
  int get focusedMinutes => focusedSeconds ~/ 60;
  bool get enough => sessionCount >= webMinSessions;

  /// Time the page was in front of the student divided by the whole session time (FR-015).
  /// Null below three sessions.
  double? get realFocusShare {
    final total = focusedSeconds + awaySeconds;
    if (!enough || total <= 0) return null;
    return focusedSeconds / total;
  }

  /// Times the student left, per hour of session time (FR-015). Null below three sessions.
  double? get awayPerHour {
    final hours = (focusedSeconds + awaySeconds) / 3600;
    if (!enough || hours <= 0) return null;
    return leaves / hours;
  }
}

/// Minutes focused per day of [days], in order.
List<int> webMinutesPerDay(Iterable<Session> sessions, List<DateTime> days) {
  final seconds = {for (final d in days) dateOnly(d): 0};
  for (final s in sessions) {
    final day = dateOnly(s.start);
    if (seconds.containsKey(day)) seconds[day] = seconds[day]! + s.focusedSeconds;
  }
  return [for (final d in days) seconds[dateOnly(d)]! ~/ 60];
}

/// The golden-hours grid: for each slot of [webSlots] and each day of [days], 0 (no study) to 3.
class WebHeat {
  const WebHeat(this.levels, this.bestSlot, this.bestDay);

  /// With [byWeekday] the sessions of a whole term are added up by weekday ([days] then names the
  /// seven weekdays, Monday first).
  factory WebHeat.of(Iterable<Session> sessions, List<DateTime> days, {bool byWeekday = false}) {
    final grid = [for (var _ in webSlots) List<int>.filled(days.length, 0)];
    for (final s in sessions) {
      if (s.focusedSeconds <= 0) continue;
      final col = byWeekday
          ? s.start.weekday - 1
          : days.indexWhere((d) => dateOnly(d) == dateOnly(s.start));
      if (col < 0) continue;
      final row = webSlots.indexOf(TermRules.timeOf(s.start));
      grid[row][col] += s.focusedSeconds;
    }
    var top = 0;
    var bestRow = -1;
    var bestCol = -1;
    for (var r = 0; r < grid.length; r++) {
      for (var c = 0; c < days.length; c++) {
        if (grid[r][c] > top) {
          top = grid[r][c];
          bestRow = r;
          bestCol = c;
        }
      }
    }
    final levels = [
      for (final row in grid)
        [
          for (final v in row)
            v == 0
                ? 0
                : v * 3 <= top
                ? 1
                : v * 3 <= top * 2
                ? 2
                : 3,
        ],
    ];
    return WebHeat(
      levels,
      bestRow < 0 ? null : webSlots[bestRow],
      bestCol < 0 ? null : days[bestCol],
    );
  }

  /// `levels[slot][day]`, 0 to 3.
  final List<List<int>> levels;
  final StudyTime? bestSlot;
  final DateTime? bestDay;

  bool get isEmpty => bestSlot == null;
}

/// What Dizzy says about the week (the dark banner of Thống kê).
class WebRemark {
  const WebRemark(this.title, this.body, {this.enough = true});

  final String title;
  final String body;

  /// False when the remark only says the data is not enough yet.
  final bool enough;
}

abstract final class WebRemarks {
  static const WebRemark notEnough = WebRemark(
    'Chưa đủ dữ liệu',
    'Dizzy cần ít nhất $webMinSessions phiên Focus để nhận xét.',
    enough: false,
  );

  /// Compares how often the student left in the busiest and the calmest part of the day.
  static WebRemark of(Iterable<Session> sessions) {
    final list = sessions.where((s) => s.focusedSeconds > 0).toList();
    if (list.length < webMinSessions) return notEnough;
    final seconds = <StudyTime, int>{};
    final leaves = <StudyTime, int>{};
    final counts = <StudyTime, int>{};
    for (final s in list) {
      final t = TermRules.timeOf(s.start);
      seconds[t] = (seconds[t] ?? 0) + s.focusedSeconds + s.awaySeconds;
      leaves[t] = (leaves[t] ?? 0) + s.distractionCount;
      counts[t] = (counts[t] ?? 0) + 1;
    }
    final rates = <StudyTime, double>{
      for (final t in seconds.keys)
        if (counts[t]! >= 2 && seconds[t]! > 0) t: leaves[t]! / (seconds[t]! / 3600),
    };
    if (rates.length < 2) {
      return const WebRemark(
        'Dizzy chưa thấy khác biệt rõ',
        'Học thêm vào nhiều buổi khác nhau để Dizzy so sánh được.',
      );
    }
    final high = rates.entries.reduce((a, b) => b.value > a.value ? b : a);
    final low = rates.entries.reduce((a, b) => b.value < a.value ? b : a);
    if (high.value <= 0 || high.key == low.key) {
      return const WebRemark('Tuần này bạn học rất đều', 'Dizzy chưa thấy buổi nào bạn hay rời.');
    }
    final hi = webSlotWord(high.key);
    final lo = webSlotWord(low.key);
    if (low.value == 0) {
      return WebRemark(
        'Buổi $hi bạn rời Focus, buổi $lo thì không',
        'Thử đặt phiên khó vào buổi $lo, buổi $hi để việc nhẹ hơn.',
      );
    }
    final ratio = high.value / low.value;
    if (ratio < 1.5) {
      return const WebRemark(
        'Các buổi trong ngày đều giống nhau',
        'Bạn rời Focus với nhịp gần như nhau ở mọi buổi.',
      );
    }
    final times = (ratio - 2).abs() < .25 ? 'gấp đôi' : 'gấp ${WebDates.decimal(ratio)} lần';
    return WebRemark(
      'Buổi $hi bạn rời Focus nhiều $times buổi $lo',
      'Thử đặt phiên khó vào buổi $lo, buổi $hi để việc nhẹ hơn.',
    );
  }
}

/// Study days of a subject's habit that reached its planned minutes in [from]..[to], capped at the
/// planned days per week (the share in `TermRules.planShare`, as counts for the card "Buổi học
/// tuần này so với kế hoạch").
({int done, int planned}) webSubjectWeek(
  Iterable<Session> sessions, {
  required String? habitId,
  required int daysPerWeek,
  required int minutesPerDay,
  required DateTime weekStart,
}) {
  if (habitId == null) return (done: 0, planned: daysPerWeek);
  final seconds = <DateTime, int>{};
  for (final s in sessions) {
    if (s.habitId != habitId) continue;
    final day = dateOnly(s.start);
    seconds[day] = (seconds[day] ?? 0) + s.focusedSeconds;
  }
  var studied = 0;
  for (var i = 0; i < 7; i++) {
    final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
    if ((seconds[day] ?? 0) >= minutesPerDay * 60) studied++;
  }
  return (done: math.min(studied, daysPerWeek), planned: daysPerWeek);
}

/// Minutes per week of a term, one entry per week from the week of [from] to the week of [to].
List<({DateTime start, int minutes})> webMinutesPerWeek(
  Iterable<Session> sessions,
  DateTime from,
  DateTime to,
) {
  final weeks = <({DateTime start, int minutes})>[];
  var start = WebDates.weekStart(from);
  final last = WebDates.weekStart(to);
  while (!start.isAfter(last) && weeks.length < 26) {
    var seconds = 0;
    for (final s in sessions) {
      final day = dateOnly(s.start);
      if (!day.isBefore(start) && day.isBefore(DateTime(start.year, start.month, start.day + 7))) {
        seconds += s.focusedSeconds;
      }
    }
    weeks.add((start: start, minutes: seconds ~/ 60));
    start = DateTime(start.year, start.month, start.day + 7);
  }
  return weeks;
}
