// 3.5 Diji (spec 032): the ladder, quiet hours, late nights and the mute, as pure functions
// (contracts/diji.md). Tests: test/diji_rules_test.dart.
import '../data/models/diji_settings.dart';
import '../l10n/diji_copy.dart';
import 'diji_config.dart';

/// What a nudge says.
enum DijiNudgeKind { gentle, clip, last, sleep }

/// One notification planned for the current absence.
class DijiNudge {
  const DijiNudge({
    required this.number,
    required this.after,
    required this.at,
    required this.minutesAway,
    required this.kind,
  });

  /// Which nudge of the session this is, 1 to [DijiConfig.maxPerSession].
  final int number;

  /// Real time from leaving, and the moment it is due.
  final Duration after;
  final DateTime at;

  /// Minutes away it speaks of, in session time.
  final int minutesAway;
  final DijiNudgeKind kind;
}

/// One step of the Kiên trì ladder (spec 037, ADR-0021) planned for the current absence.
class DijiLadderStep {
  const DijiLadderStep({
    required this.step,
    required this.after,
    required this.at,
    required this.situation,
    this.late = false,
  });

  /// 1 to 5: which of the five steps.
  final int step;

  /// Real time from leaving, and the moment it is due.
  final Duration after;
  final DateTime at;
  final DijiSituation situation;

  /// The very-late-night advice replaces the step (spec 032); nothing follows it.
  final bool late;
}

class DijiRules {
  DijiRules._();

  /// The day written when the student mutes Diji.
  static String dayOf(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-'
      '${time.day.toString().padLeft(2, '0')}';

  /// Diji is on and not muted for the day of [now].
  static bool isActive(DijiSettings settings, DateTime now) =>
      settings.enabled && settings.mutedOn != dayOf(now);

  /// Whether [time] falls in the quiet hours; the end minute itself is no longer quiet.
  static bool isQuiet(DijiSettings settings, DateTime time) {
    final minute = time.hour * 60 + time.minute;
    final start = settings.quietStart;
    final end = settings.quietEnd;
    if (start == end) return false;
    return start < end ? minute >= start && minute < end : minute >= start || minute < end;
  }

  static bool isLateNight(DateTime time) =>
      time.hour >= DijiConfig.lateFromHour && time.hour < DijiConfig.lateUntilHour;

  /// The threshold in real time; demo mode shortens it like the session clock.
  static Duration threshold(DijiSettings settings, int timeScale) =>
      Duration(minutes: settings.thresholdMinutes) ~/ timeScale;

  /// The notifications for an absence starting at [leftAt], when [used] were already delivered in
  /// this session and the session ends [sessionLeft] (real time) after leaving. Quiet ones are
  /// dropped and do not use up a place.
  static List<DijiNudge> plan({
    required DijiSettings settings,
    required DateTime leftAt,
    required Duration sessionLeft,
    int used = 0,
    int timeScale = 1,
  }) {
    if (!isActive(settings, leftAt)) return const [];
    final first = threshold(settings, timeScale);
    final step = DijiConfig.interval ~/ timeScale;
    final nudges = <DijiNudge>[];
    for (var i = 0; used + nudges.length < DijiConfig.maxPerSession; i++) {
      final after = first + step * i;
      if (after >= sessionLeft) break;
      final at = leftAt.add(after);
      if (isQuiet(settings, at)) continue;
      final number = used + nudges.length + 1;
      final late = isLateNight(at);
      nudges.add(
        DijiNudge(
          number: number,
          after: after,
          at: at,
          minutesAway: settings.thresholdMinutes + DijiConfig.interval.inMinutes * i,
          kind: late ? DijiNudgeKind.sleep : kindOf(number, settings),
        ),
      );
      // Late at night one message is enough.
      if (late) break;
    }
    return nudges;
  }

  static DijiNudgeKind kindOf(int number, DijiSettings settings) => switch (number) {
    1 => DijiNudgeKind.gentle,
    2 => settings.suggestClip ? DijiNudgeKind.clip : DijiNudgeKind.gentle,
    _ => DijiNudgeKind.last,
  };

  /// How many of [plan] were due by [now], so they count against the session.
  static int delivered(List<DijiNudge> plan, DateTime now) =>
      plan.where((nudge) => !nudge.at.isAfter(now)).length;

  /// Whether the return after [away] gets Diji's sheet instead of the usual feedback.
  static bool takesOverReturn(
    DijiSettings settings, {
    required DateTime now,
    required Duration away,
    int timeScale = 1,
  }) => isActive(settings, now) && away >= threshold(settings, timeScale);

  // --- Spec 037, ADR-0021: the Kiên trì ladder. ---

  /// Dizzy went to sleep on [now]'s day (step 5): nothing more that day, in or out of a session.
  static bool isAsleep(DijiSettings settings, DateTime now) => settings.sleptOn == dayOf(now);

  /// The five steps after leaving at [leftAt]. [usedInSession] were already delivered in this
  /// session and [deliveredToday] today (both ladder only). Nothing is planned when the tone is
  /// not Kiên trì, Dizzy is off, muted or asleep, or the screen is off at the moment of leaving.
  /// Quiet steps are dropped and take no place; the caps are [DijiConfig.maxLadderPerSession] and
  /// [DijiConfig.maxLadderPerDay]. [streak] picks the "bắt đầu lại" wording of step 2 when 0.
  static List<DijiLadderStep> ladder({
    required DijiSettings settings,
    required DateTime leftAt,
    required Duration sessionLeft,
    required int streak,
    int usedInSession = 0,
    int deliveredToday = 0,
    bool screenOn = true,
    int timeScale = 1,
  }) {
    if (!screenOn || !isActive(settings, leftAt) || isAsleep(settings, leftAt)) return const [];
    if (settings.effectiveTone(dayOf(leftAt)) != DijiTone.persistent) return const [];
    final steps = <DijiLadderStep>[];
    for (var i = 0; i < DijiConfig.ladderMinutes.length; i++) {
      final number = i + 1;
      if (usedInSession + steps.length >= DijiConfig.maxLadderPerSession) break;
      if (deliveredToday + steps.length >= DijiConfig.maxLadderPerDay) break;
      final after = Duration(minutes: DijiConfig.ladderMinutes[i]) ~/ timeScale;
      if (after >= sessionLeft) break;
      if (number == 3 && !settings.suggestClip) continue;
      final at = leftAt.add(after);
      if (isQuiet(settings, at)) continue;
      final late = isLateNight(at);
      steps.add(
        DijiLadderStep(
          step: number,
          after: after,
          at: at,
          late: late,
          situation: late ? DijiSituation.ladder5 : _situationOf(number, streak),
        ),
      );
      if (late) break;
    }
    return steps;
  }

  static DijiSituation _situationOf(int step, int streak) => switch (step) {
    1 => DijiSituation.ladder1,
    2 => streak > 0 ? DijiSituation.ladder2 : DijiSituation.ladder2Zero,
    3 => DijiSituation.ladder3,
    4 => DijiSituation.ladder4,
    _ => DijiSituation.ladder5,
  };

  /// Whether the ladder stops for the day after step [step] was delivered (only step 5 does).
  static bool sleepsAfter(DijiLadderStep step) => step.step == 5 || step.late;

  /// Two swipes away in a row: the tone is Nhẹ nhàng again from the next day.
  static bool ladderBackOff(int swipesInARow) => swipesInARow >= DijiConfig.ladderSwipeLimit;

  /// The day after [today], as `yyyy-MM-dd`.
  static String nextDay(DateTime today) => dayOf(DateTime(today.year, today.month, today.day + 1));
}
