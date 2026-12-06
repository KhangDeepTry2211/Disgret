// 3.5 Diji (spec 032): the settings, and the controller that turns the focus session's own leave
// and return into notifications. No second detection of distraction.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/habit_science.dart';
import '../data/models/diji_reaction.dart';
import '../data/models/diji_settings.dart';
import '../data/repositories/diji_reaction_repository.dart';
import '../data/repositories/diji_settings_repository.dart';
import '../l10n/diji_copy.dart';
import '../services/diji_config.dart';
import '../services/diji_daily_plan.dart';
import '../services/diji_notifier.dart';
import '../services/diji_rules.dart';
import '../services/focus_session_timer.dart';
import '../services/plan_reminders.dart';
import 'app_providers.dart';
import 'focus_session_provider.dart';
import 'term_providers.dart';

final dijiRepositoryProvider = Provider((ref) => DijiSettingsRepository());

final dijiReactionRepositoryProvider = Provider((ref) => DijiReactionRepository());

final dijiNotificationsProvider = Provider<DijiNotifications>(
  (ref) => kIsWeb || defaultTargetPlatform != TargetPlatform.android
      ? const NoDijiNotifications()
      : LocalDijiNotifications(),
);

class DijiSettingsNotifier extends Notifier<DijiSettings> {
  @override
  DijiSettings build() => ref.watch(dijiRepositoryProvider).settings;

  Future<void> change(DijiSettings settings) async {
    final before = state;
    state = settings;
    await ref.read(dijiRepositoryProvider).save(settings);
    // Spec 037 FR-007: turning Dizzy or one of its features off is a measurement, kept locally.
    final reactions = ref.read(dijiReactionRepositoryProvider);
    if (before.enabled && !settings.enabled) {
      await reactions.markTurnedOff(DijiFeature.ladder);
      await reactions.markTurnedOff(DijiFeature.daily);
    } else {
      if (before.tone == DijiTone.persistent && settings.tone != DijiTone.persistent) {
        await reactions.markTurnedOff(DijiFeature.ladder);
      }
      if (before.dailyStart && !settings.dailyStart) {
        await reactions.markTurnedOff(DijiFeature.daily);
      }
    }
  }

  /// "Hôm nay đừng nhắc nữa".
  Future<void> muteToday() =>
      change(state.copyWith(mutedOn: DijiRules.dayOf(ref.read(clockProvider)())));
}

final dijiSettingsProvider = NotifierProvider<DijiSettingsNotifier, DijiSettings>(
  DijiSettingsNotifier.new,
);

/// The reminders before a term date or a milestone (spec 033), planned again whenever the records,
/// the settings or the day change.
final planRemindersProvider = Provider<List<PlanReminder>>((ref) {
  ref.watch(todayProvider);
  final plan = PlanReminders.plan(
    terms: ref.watch(termsProvider),
    milestones: ref.watch(milestonesProvider),
    settings: ref.watch(dijiSettingsProvider),
    now: ref.read(clockProvider)(),
  );
  // ADR-0022: an evening start nudge near a goal replaces that day's plan reminder.
  final evenings = DijiDailyPlan.daysWithEvening(ref.watch(dijiDailyPlanProvider));
  if (evenings.isEmpty) return plan;
  return [
    for (final reminder in plan)
      if (!evenings.contains(DijiRules.dayOf(reminder.at))) reminder,
  ];
});

/// The dates a semester goal (spec 033) falls on: term tests and milestones not yet done.
final dijiGoalDatesProvider = Provider<List<DateTime>>(
  (ref) => [
    for (final term in ref.watch(termsProvider)) ...[term.midtermDate, term.finalDate],
    for (final milestone in ref.watch(milestonesProvider))
      if (!milestone.isAchieved) milestone.due,
  ],
);

/// Tasks per day for the next [DijiConfig.dailyHorizonDays] days: the habits due that day and,
/// for today, those ticked. Later days have none ticked yet. Names are never read.
final dijiDayTasksProvider = Provider<Map<String, DijiDayTasks>>((ref) {
  final today = ref.watch(todayProvider);
  final habits = ref.watch(habitsProvider);
  final logs = ref.watch(habitLogsProvider);
  final result = <String, DijiDayTasks>{};
  for (var i = 0; i < DijiConfig.dailyHorizonDays; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    var tasks = 0;
    var done = 0;
    for (final habit in habits) {
      final history = HabitHistory.of(habit, logs);
      if (!history.isDueOn(day)) continue;
      tasks++;
      if (history.isDone(day)) done++;
    }
    result[DijiRules.dayOf(day)] = DijiDayTasks(tasks: tasks, done: done);
  }
  return result;
});

/// What part B (ADR-0022) plans, from today's data. Recomputed when a task, a goal, a setting or
/// the day changes; the app also asks again on every open.
final dijiDailyPlanProvider = Provider<List<DijiDailyNudge>>((ref) {
  final session = ref.watch(focusSessionProvider);
  return DijiDailyPlan.plan(
    settings: ref.watch(dijiSettingsProvider),
    now: ref.read(clockProvider)(),
    tasksByDay: ref.watch(dijiDayTasksProvider),
    goalDates: ref.watch(dijiGoalDatesProvider),
    breakRunning: session.breakRemaining != null,
  );
});

/// What "Xem thử" can send (spec 037).
enum DijiPreviewKind { gentle, direct, persistent, daily }

class DijiController {
  DijiController(this._ref);

  final Ref _ref;

  /// The session [_used] counts for.
  String? _sessionId;
  int _used = 0;

  /// The nudges of the current absence.
  List<DijiNudge> _planned = const [];
  final List<Timer> _timers = [];

  /// The Kiên trì steps of the current absence (spec 037, ADR-0021).
  List<DijiLadderStep> _ladder = const [];

  /// Bumped on every leave and return, so a slow screen-state answer cannot plan a stale ladder.
  int _leaveToken = 0;

  /// When a Dizzy notification was last tapped; a tap is not a swipe.
  DateTime? _tappedAt;

  /// The last variant of each sentence group, so the next one differs (loaded on first use).
  Map<String, int>? _lastVariants;

  /// The session and focused time at which the first five minutes are done.
  (String, Duration)? _milestone;

  /// Nudges already delivered in the current session.
  @visibleForTesting
  int get used => _used;

  @visibleForTesting
  List<DijiNudge> get planned => _planned;

  /// Demo mode shortens Diji's waits like the session clock.
  int get timeScale =>
      (_ref.read(profileProvider)?.demoMode ?? false) ? FocusSessionTimer.demoTimeScale : 1;

  /// The student left DisGret; call after the session has noted it.
  void appLeft() {
    final session = _ref.read(focusSessionProvider);
    // A pause (reels) or an intentional break is not a distraction.
    if (!session.isRunning || session.isPaused || session.breakRemaining != null) return;

    silence();
    final id = _ref.read(focusSessionProvider.notifier).sessionId;
    if (id != _sessionId) {
      _sessionId = id;
      _used = 0;
    }

    final settings = _ref.read(dijiSettingsProvider);
    final now = _ref.read(clockProvider)();
    if (settings.effectiveTone(DijiRules.dayOf(now)) == DijiTone.persistent) {
      unawaited(_planLadder(session, settings, now));
      return;
    }
    final scale = timeScale;
    _planned = DijiRules.plan(
      settings: settings,
      leftAt: _ref.read(clockProvider)(),
      sessionLeft: session.remaining ~/ scale,
      used: _used,
      timeScale: scale,
    );
    final notifications = _ref.read(dijiNotificationsProvider);
    for (final nudge in _planned) {
      final id = DijiConfig.notificationIds[nudge.number - 1];
      final notice = DijiNotice.of(nudge, settings.tone);
      unawaited(notifications.schedule(id, notice, nudge.at));
      _timers.add(Timer(nudge.after, () => unawaited(notifications.show(id, notice))));
    }
  }

  /// The student is back ([returned]), or something else already spoke to them (the intervention,
  /// a break, the end of the session): what was due counts, the rest is cancelled.
  void silence({bool returned = false}) {
    _leaveToken++;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    if (_ladder.isNotEmpty) {
      final steps = _ladder;
      _ladder = const [];
      _used += steps.where((step) => !step.at.isAfter(_ref.read(clockProvider)())).length;
      unawaited(_settleLadder(returned: returned));
      return;
    }
    if (_planned.isEmpty) return;
    _used += DijiRules.delivered(_planned, _ref.read(clockProvider)());
    _planned = const [];
    unawaited(_ref.read(dijiNotificationsProvider).cancelAll());
  }

  // --- Spec 037: the Kiên trì ladder (ADR-0021). ---

  DijiReactionRepository get _reactions => _ref.read(dijiReactionRepositoryProvider);

  DijiLine _line(DijiSituation situation, DijiTone tone, DijiSlots slots) {
    final memory = _lastVariants ??= _reactions.lastVariants;
    final key = '${situation.name}_${tone.name}';
    final count = DijiCopy.variants(situation, tone).length;
    final index = DijiCopy.nextIndex(count, last: memory[key]);
    memory[key] = index;
    unawaited(_reactions.saveLastVariant(key, index));
    return DijiCopy.line(situation, tone, index, slots);
  }

  Future<void> _planLadder(FocusSessionState session, DijiSettings settings, DateTime now) async {
    final token = _leaveToken;
    final screen = await _ref.read(nativeBridgeProvider).screenState();
    // Back already, or a locked screen: that is not a distraction.
    if (token != _leaveToken || !screen.inUse) return;
    await _reactions.markDue(now);
    final steps = DijiRules.ladder(
      settings: settings,
      leftAt: now,
      sessionLeft: session.remaining ~/ timeScale,
      streak: _ref.read(overallStreakProvider),
      usedInSession: _used,
      deliveredToday: _reactions.reactions.deliveredOn(DijiFeature.ladder, DijiRules.dayOf(now)),
      timeScale: timeScale,
    );
    if (token != _leaveToken || steps.isEmpty) return;
    _ladder = steps;
    final notifications = _ref.read(dijiNotificationsProvider);
    final slots = DijiSlots(streak: _ref.read(overallStreakProvider));
    final planned = <DijiReaction>[];
    for (final step in steps) {
      final id = DijiConfig.ladderIds[step.step - 1];
      final notice = DijiNotice.ladder(step, _line(step.situation, DijiTone.persistent, slots));
      planned.add(
        DijiReaction(
          id: step.at.millisecondsSinceEpoch + id,
          feature: DijiFeature.ladder,
          situation: step.situation.name,
          day: DijiRules.dayOf(step.at),
          plannedAt: step.at,
          notificationId: id,
        ),
      );
      unawaited(notifications.schedule(id, notice, step.at));
      _timers.add(
        Timer(step.after, () {
          unawaited(notifications.show(id, notice));
          unawaited(_reactions.markDue(_ref.read(clockProvider)()));
          if (DijiRules.sleepsAfter(step)) unawaited(_sleep());
        }),
      );
    }
    await _reactions.replacePlanned(DijiFeature.ladder, now, planned);
  }

  /// Step 5 was delivered: Dizzy sleeps for the rest of the day (ADR-0021).
  Future<void> _sleep() {
    final notifier = _ref.read(dijiSettingsProvider.notifier);
    return notifier.change(
      _ref
          .read(dijiSettingsProvider)
          .copyWith(sleptOn: DijiRules.dayOf(_ref.read(clockProvider)())),
    );
  }

  /// The return (or the end of the ladder): detect swipes, count answers, cancel what is left.
  Future<void> _settleLadder({required bool returned}) async {
    final notifications = _ref.read(dijiNotificationsProvider);
    final now = _ref.read(clockProvider)();
    await _reactions.markDue(now);
    if (!returned) {
      await _reactions.replacePlanned(DijiFeature.ladder, now, const []);
      await notifications.cancelAll();
      return;
    }
    // A tapped button may arrive just after the app resumes: a tap is not a swipe.
    await Future<void>.delayed(DijiConfig.actionGrace);
    final tapped = _tappedAt;
    final wasTapped =
        tapped != null &&
        _ref.read(clockProvider)().difference(tapped).abs() < DijiConfig.actionGrace * 6;
    if (!wasTapped) {
      await _reactions.markSwiped(DijiFeature.ladder, await notifications.activeIds());
    }
    await _reactions.answerAndDropAhead(DijiFeature.ladder, _ref.read(clockProvider)());
    await notifications.cancelAll();
    await reconcile();
  }

  /// The screen turned off while the app process lives: not a distraction, cancel the ladder.
  void screenOff() {
    // The broadcast can arrive while _planLadder still waits for the screen state: bumping the
    // token makes that pending plan give up instead of scheduling alarms on a dark screen.
    if (_ladder.isEmpty) {
      _leaveToken++;
      return;
    }
    silence();
  }

  /// A Dizzy notification or button was tapped (it counts as an answer, never a swipe).
  Future<void> noteTap(DijiFeature feature) async {
    final now = _ref.read(clockProvider)();
    _tappedAt = now;
    await _reactions.markDue(now);
    await _reactions.answerOpen(feature, now);
  }

  /// A task was ticked or a session started: a start nudge delivered before it is answered.
  Future<void> noteStudyActivity() async {
    final now = _ref.read(clockProvider)();
    await _reactions.markDue(now);
    await _reactions.answerOpen(DijiFeature.daily, now);
  }

  /// At app open: what was due counts as delivered, and notifications that left the shade without
  /// an answer count as swiped away. This is an approximation (docs/architecture).
  Future<void> reconcile() async {
    final notifications = _ref.read(dijiNotificationsProvider);
    if (!notifications.isSupported) return;
    final now = _ref.read(clockProvider)();
    await _reactions.markDue(now);
    final tapped = _tappedAt;
    final recentTap = tapped != null && now.difference(tapped).abs() < DijiConfig.actionGrace * 6;
    if (!recentTap) {
      final active = await notifications.activeIds();
      await _reactions.markSwiped(DijiFeature.ladder, active);
      await _reactions.markSwiped(DijiFeature.daily, active);
    }
    // Found on the emulator: a ladder planned before the app was killed survives the process and
    // would fire after the student is back. Nothing is live in this process, so drop it.
    if (_ladder.isEmpty && _planned.isEmpty) await notifications.cancelAll();
    final reactions = _reactions.reactions;
    var settings = _ref.read(dijiSettingsProvider);
    final today = DijiRules.dayOf(now);
    final slept = reactions.items.any(
      (r) => r.situation == DijiSituation.ladder5.name && r.delivered && r.day == today,
    );
    if (slept && settings.sleptOn != today) settings = settings.copyWith(sleptOn: today);
    if (DijiRules.ladderBackOff(reactions.swipesInARow(DijiFeature.ladder)) &&
        settings.tone == DijiTone.persistent &&
        settings.toneRevertFrom == null) {
      settings = settings.copyWith(toneRevertFrom: DijiRules.nextDay(now), toneBackNotice: true);
      await _reactions.markHandled(DijiFeature.ladder);
    }
    if (DijiDailyPlan.dailyBackOff(reactions.swipesInARow(DijiFeature.daily))) {
      settings = settings.copyWith(lessUntil: DijiDailyPlan.lessUntilFor(now), lessNotice: true);
      await _reactions.markHandled(DijiFeature.daily);
    }
    // Back to Nhẹ nhàng once the revert day has come.
    if (settings.tone == DijiTone.persistent &&
        settings.effectiveTone(today) != DijiTone.persistent) {
      settings = settings.copyWith(tone: DijiTone.gentle, clearToneRevert: true);
    }
    if (!mapEquals(settings.toMap(), _ref.read(dijiSettingsProvider).toMap())) {
      await _ref.read(dijiSettingsProvider.notifier).change(settings);
    }
  }

  // --- Spec 037: the daily start nudges (ADR-0022). ---

  /// True when Dizzy has anything on: the persistent tone, part B, or measurements left behind.
  bool get hasDizzyWork {
    final settings = _ref.read(dijiSettingsProvider);
    return settings.dailyStart ||
        settings.tone == DijiTone.persistent ||
        _reactions.reactions.items.isNotEmpty;
  }

  bool _dailyPlanned = false;

  /// Plans the next three days again from today's data, replacing what was planned before. Unless
  /// [force], nothing happens while part B is off and nothing is planned.
  Future<void> replanDaily({bool force = false}) async {
    final notifications = _ref.read(dijiNotificationsProvider);
    if (!notifications.isSupported) return;
    final settings = _ref.read(dijiSettingsProvider);
    if (!force && !settings.dailyStart && !_dailyPlanned) return;
    final now = _ref.read(clockProvider)();
    // Computed here, with the clock of this moment, rather than read from the provider (which
    // only recomputes when its data changes).
    final plan = DijiDailyPlan.plan(
      settings: settings,
      now: now,
      tasksByDay: _ref.read(dijiDayTasksProvider),
      goalDates: _ref.read(dijiGoalDatesProvider),
      breakRunning: _ref.read(focusSessionProvider).breakRemaining != null,
    );
    final items = <DijiPlannedNotice>[];
    final planned = <DijiReaction>[];
    for (final nudge in plan) {
      final tone = settings.effectiveTone(nudge.day);
      final notice = DijiNotice.daily(nudge, _line(nudge.situation, tone, nudge.slots));
      items.add(DijiPlannedNotice(nudge.id, notice, nudge.at));
      planned.add(
        DijiReaction(
          id: nudge.at.millisecondsSinceEpoch + nudge.id,
          feature: DijiFeature.daily,
          situation: nudge.situation.name,
          day: nudge.day,
          plannedAt: nudge.at,
          notificationId: nudge.id,
        ),
      );
    }
    _dailyPlanned = items.isNotEmpty;
    await notifications.replaceDaily(items);
    await _reactions.replacePlanned(DijiFeature.daily, now, planned);
  }

  /// "Bắt đầu 5 phút": a first small goal inside the running session.
  void startMilestone() {
    final id = _ref.read(focusSessionProvider.notifier).sessionId;
    if (id == null) return;
    _milestone = (id, _ref.read(focusSessionProvider).focused + DijiConfig.milestone);
  }

  /// True once, when the running session reaches the milestone.
  bool takeMilestone(FocusSessionState session) {
    final milestone = _milestone;
    if (milestone == null || !session.isRunning) return false;
    if (_ref.read(focusSessionProvider.notifier).sessionId != milestone.$1) {
      _milestone = null;
      return false;
    }
    if (session.focused < milestone.$2) return false;
    _milestone = null;
    return true;
  }

  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    for (final timer in _previewTimers) {
      timer.cancel();
    }
  }

  // --- Spec 037: "Xem thử". ---

  final List<Timer> _previewTimers = [];

  /// The sample notifications of [kind], in the order they are sent.
  List<DijiNotice> previewNotices(DijiPreviewKind kind) {
    final now = _ref.read(clockProvider)();
    switch (kind) {
      case DijiPreviewKind.gentle || DijiPreviewKind.direct:
        final tone = kind == DijiPreviewKind.gentle ? DijiTone.gentle : DijiTone.direct;
        DijiNudge nudge(int number, DijiNudgeKind kind) =>
            DijiNudge(number: number, after: Duration.zero, at: now, minutesAway: 5, kind: kind);
        return [
          DijiNotice.of(nudge(1, DijiNudgeKind.gentle), tone),
          DijiNotice.of(nudge(2, DijiNudgeKind.clip), tone),
        ];
      case DijiPreviewKind.persistent:
        final slots = DijiSlots(streak: _ref.read(overallStreakProvider));
        return [
          for (var i = 0; i < DijiConfig.ladderMinutes.length; i++)
            () {
              final step = DijiLadderStep(
                step: i + 1,
                after: Duration(minutes: DijiConfig.ladderMinutes[i]),
                at: now,
                situation: switch (i) {
                  0 => DijiSituation.ladder1,
                  1 => slots.streak > 0 ? DijiSituation.ladder2 : DijiSituation.ladder2Zero,
                  2 => DijiSituation.ladder3,
                  3 => DijiSituation.ladder4,
                  _ => DijiSituation.ladder5,
                },
              );
              return DijiNotice.ladder(
                step,
                DijiCopy.line(step.situation, DijiTone.persistent, 0, slots),
              );
            }(),
        ];
      case DijiPreviewKind.daily:
        final tone = _ref.read(dijiSettingsProvider).effectiveTone(DijiRules.dayOf(now));
        DijiDailyNudge nudge(DijiSituation situation, int id) => DijiDailyNudge(
          id: id,
          at: now,
          day: DijiRules.dayOf(now),
          situation: situation,
          slots: const DijiSlots(tasks: 3, left: 3),
          evening: false,
        );
        return [
          for (final (situation, id) in [
            (DijiSituation.morningTasks, 0),
            (DijiSituation.followUp, 1),
          ])
            DijiNotice.daily(
              nudge(situation, id),
              DijiCopy.line(situation, tone, 0, const DijiSlots(tasks: 3, left: 3)),
            ),
        ];
    }
  }

  /// Sends the samples of [kind]: the first after [DijiConfig.previewDelay], the next ones that far
  /// apart. Completes after the last. Shown by the running app (an inexact alarm could be minutes
  /// late), so the app must stay open for the 5 seconds; it may be in the background.
  Future<void> sendPreview(DijiPreviewKind kind) {
    final notifications = _ref.read(dijiNotificationsProvider);
    if (!notifications.isSupported) return Future.value();
    final notices = previewNotices(kind);
    final done = Completer<void>();
    for (var i = 0; i < notices.length; i++) {
      _previewTimers.add(
        Timer(DijiConfig.previewDelay * (i + 1), () {
          unawaited(notifications.show(DijiConfig.previewFirstId + i, notices[i]));
          if (i == notices.length - 1 && !done.isCompleted) done.complete();
        }),
      );
    }
    return done.future;
  }

  /// Called by the app on every change of the session: a finish, a break or the intervention
  /// silences Diji.
  void onSession(FocusSessionState? previous, FocusSessionState next) {
    final intervened = next.interventionCount > (previous?.interventionCount ?? 0);
    if (!next.isRunning || next.breakRemaining != null || intervened) silence();
    // A session that starts answers a start nudge (ADR-0022).
    if (next.isRunning && !(previous?.isRunning ?? false)) unawaited(noteStudyActivity());
  }
}

final dijiControllerProvider = Provider<DijiController>((ref) {
  final controller = DijiController(ref);
  ref.onDispose(controller.dispose);
  return controller;
});
