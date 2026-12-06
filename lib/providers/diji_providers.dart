// 3.5 Diji (spec 032): the settings, and the controller that turns the focus session's own leave
// and return into notifications. No second detection of distraction.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/diji_settings.dart';
import '../data/repositories/diji_settings_repository.dart';
import '../services/diji_config.dart';
import '../services/diji_notifier.dart';
import '../services/diji_rules.dart';
import '../services/focus_session_timer.dart';
import '../services/plan_reminders.dart';
import 'app_providers.dart';
import 'focus_session_provider.dart';
import 'term_providers.dart';

final dijiRepositoryProvider = Provider((ref) => DijiSettingsRepository());

final dijiNotificationsProvider = Provider<DijiNotifications>(
  (ref) => kIsWeb || defaultTargetPlatform != TargetPlatform.android
      ? const NoDijiNotifications()
      : LocalDijiNotifications(),
);

class DijiSettingsNotifier extends Notifier<DijiSettings> {
  @override
  DijiSettings build() => ref.watch(dijiRepositoryProvider).settings;

  Future<void> change(DijiSettings settings) async {
    state = settings;
    await ref.read(dijiRepositoryProvider).save(settings);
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
  return PlanReminders.plan(
    terms: ref.watch(termsProvider),
    milestones: ref.watch(milestonesProvider),
    settings: ref.watch(dijiSettingsProvider),
    now: ref.read(clockProvider)(),
  );
});

class DijiController {
  DijiController(this._ref);

  final Ref _ref;

  /// The session [_used] counts for.
  String? _sessionId;
  int _used = 0;

  /// The nudges of the current absence.
  List<DijiNudge> _planned = const [];
  final List<Timer> _timers = [];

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

  /// The student is back, or something else already spoke to them (the intervention, a break, the
  /// end of the session): what was due counts, the rest is cancelled.
  void silence() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    if (_planned.isEmpty) return;
    _used += DijiRules.delivered(_planned, _ref.read(clockProvider)());
    _planned = const [];
    unawaited(_ref.read(dijiNotificationsProvider).cancelAll());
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
  }

  /// Called by the app on every change of the session: a finish, a break or the intervention
  /// silences Diji.
  void onSession(FocusSessionState? previous, FocusSessionState next) {
    final intervened = next.interventionCount > (previous?.interventionCount ?? 0);
    if (!next.isRunning || next.breakRemaining != null || intervened) silence();
  }
}

final dijiControllerProvider = Provider<DijiController>((ref) {
  final controller = DijiController(ref);
  ref.onDispose(controller.dispose);
  return controller;
});
