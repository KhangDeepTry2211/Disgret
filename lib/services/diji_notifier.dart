// 3.5 Diji's notifications (spec 032, contracts/diji.md): show now, set an inexact alarm as the
// fallback, cancel. No-op where there are no Android notifications.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/models/diji_settings.dart';
import '../l10n/app_strings.dart';
import '../l10n/diji_copy.dart';
import 'diji_config.dart';
import 'diji_daily_plan.dart';
import 'diji_rules.dart';
import 'local_notifications.dart';
import 'plan_reminders.dart';

/// The buttons a Diji notification can carry.
enum DijiAction {
  study('diji_study', AppStrings.dijiActionStudy),
  rest('diji_break', AppStrings.dijiActionBreak),
  clip('diji_clip', AppStrings.dijiActionClip),
  open('diji_open', AppStrings.dijiActionOpen),

  /// Part B (spec 037, ADR-0022): today's list, the plan or the semester goal, one clip.
  todayList('diji_today', DijiCopy.buttonToday),
  openPlan('diji_open_plan', DijiCopy.buttonPlan),
  motivation('diji_motivation', DijiCopy.buttonMotivation);

  const DijiAction(this.id, this.label);

  final String id;
  final String label;

  /// Null for a tap on the notification itself or an unknown id.
  static DijiAction? of(String? id) {
    for (final action in values) {
      if (action.id == id) return action;
    }
    return null;
  }
}

/// Which channel a notification uses (a channel's importance cannot be raised later).
enum DijiChannel { classic, persistent, daily }

/// The words and buttons of one nudge.
class DijiNotice {
  const DijiNotice({
    required this.title,
    required this.body,
    required this.actions,
    this.labels = const [],
    this.channel = DijiChannel.classic,
  });

  /// A step of the Kiên trì ladder (ADR-0021) with its approved sentence.
  factory DijiNotice.ladder(DijiLadderStep step, DijiLine line) {
    final (actions, labels) = switch (step.situation) {
      DijiSituation.ladder1 => (
        const [DijiAction.study, DijiAction.rest],
        const [DijiCopy.buttonReturn, DijiCopy.buttonRest],
      ),
      DijiSituation.ladder2 || DijiSituation.ladder2Zero => (
        const [DijiAction.study, DijiAction.rest],
        const [DijiCopy.buttonStudy5, DijiCopy.buttonRest],
      ),
      DijiSituation.ladder3 => (
        const [DijiAction.clip, DijiAction.study],
        const [DijiCopy.buttonClip, DijiCopy.buttonBack],
      ),
      DijiSituation.ladder4 => (
        const [DijiAction.study, DijiAction.rest],
        const [DijiCopy.buttonStudy2, DijiCopy.buttonNeedRest],
      ),
      _ => (const [DijiAction.open], const [DijiCopy.buttonFocus]),
    };
    return DijiNotice(
      title: line.title,
      body: line.body,
      actions: actions,
      labels: labels,
      channel: DijiChannel.persistent,
    );
  }

  /// A start nudge of part B (ADR-0022): never a "Để sau" button.
  factory DijiNotice.daily(DijiDailyNudge nudge, DijiLine line) {
    final withTasks =
        nudge.situation == DijiSituation.morningTasks ||
        nudge.situation == DijiSituation.morningDone;
    return DijiNotice(
      title: line.title,
      body: line.body,
      actions: [withTasks ? DijiAction.todayList : DijiAction.openPlan, DijiAction.motivation],
      channel: DijiChannel.daily,
    );
  }

  factory DijiNotice.of(DijiNudge nudge, DijiTone tone) {
    final direct = tone == DijiTone.direct;
    return switch (nudge.kind) {
      DijiNudgeKind.gentle => DijiNotice(
        title: AppStrings.dijiAwayTitle(nudge.minutesAway),
        body: AppStrings.dijiGentleBody(direct),
        actions: const [DijiAction.study, DijiAction.rest],
      ),
      DijiNudgeKind.clip => DijiNotice(
        title: AppStrings.dijiClipTitle,
        body: AppStrings.dijiClipBody(direct),
        actions: const [DijiAction.clip, DijiAction.study],
      ),
      DijiNudgeKind.last => DijiNotice(
        title: AppStrings.dijiLastTitle(direct),
        body: AppStrings.dijiLastBody(direct),
        actions: const [DijiAction.study, DijiAction.rest],
      ),
      DijiNudgeKind.sleep => DijiNotice(
        title: AppStrings.dijiSleepTitle,
        body: AppStrings.dijiSleepBody(direct),
        actions: const [DijiAction.open],
      ),
    };
  }

  final String title;
  final String body;
  final List<DijiAction> actions;

  /// Button texts, one per action; empty means the action's own label.
  final List<String> labels;
  final DijiChannel channel;

  String labelAt(int index) => index < labels.length ? labels[index] : actions[index].label;
}

/// A notification for a given moment, as part B plans them.
class DijiPlannedNotice {
  const DijiPlannedNotice(this.id, this.notice, this.at);

  final int id;
  final DijiNotice notice;
  final DateTime at;
}

abstract class DijiNotifications {
  /// False hides the Android-only parts of the settings.
  bool get isSupported;

  /// Sets the fallback alarm for [at].
  Future<void> schedule(int id, DijiNotice notice, DateTime at);

  /// Shows [notice] now, replacing the alarm with the same id.
  Future<void> show(int id, DijiNotice notice);

  /// Removes every pending and shown nudge; the reminders before a date stay.
  Future<void> cancelAll();

  void listenForTaps(void Function(DijiAction? action) onTap);

  /// Removes the pending and shown start nudges of part B (ids 7101-7199) only.
  Future<void> cancelDaily();

  /// Replaces every pending start nudge with [items] (ADR-0022).
  Future<void> replaceDaily(List<DijiPlannedNotice> items);

  /// Ids of Dizzy's notifications still in the notification shade (a swipe took the others away).
  Future<Set<int>> activeIds();

  /// A part B notification or button was tapped; null is the notification itself.
  void listenForDailyTaps(void Function(DijiAction? action) onTap);

  /// Replaces the pending reminders before a date with [plan] (spec 033).
  Future<void> replacePlan(List<PlanReminder> plan);

  void listenForPlanTaps(void Function() onTap);
}

/// Web, iOS and desktop.
class NoDijiNotifications implements DijiNotifications {
  const NoDijiNotifications();

  @override
  bool get isSupported => false;

  @override
  Future<void> schedule(int id, DijiNotice notice, DateTime at) async {}

  @override
  Future<void> show(int id, DijiNotice notice) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  void listenForTaps(void Function(DijiAction? action) onTap) {}

  @override
  Future<void> replacePlan(List<PlanReminder> plan) async {}

  @override
  void listenForPlanTaps(void Function() onTap) {}

  @override
  Future<void> cancelDaily() async {}

  @override
  Future<void> replaceDaily(List<DijiPlannedNotice> items) async {}

  @override
  Future<Set<int>> activeIds() async => const {};

  @override
  void listenForDailyTaps(void Function(DijiAction? action) onTap) {}
}

class LocalDijiNotifications implements DijiNotifications {
  LocalDijiNotifications();

  static const String _channelId = 'diji';
  static const String _planChannelId = 'diji_plan';

  final LocalNotifications _local = LocalNotifications.shared;

  /// Calls run one after another, so a cancel cannot be overtaken by an earlier show.
  Future<void> _queue = Future.value();

  Future<void> _next(Future<void> Function() work) =>
      _queue = _queue.then((_) => _local.init()).then((_) => work()).catchError((Object _) {});

  @override
  bool get isSupported => true;

  NotificationDetails _details(DijiNotice notice) {
    final (id, name, description) = switch (notice.channel) {
      DijiChannel.classic => (
        _channelId,
        AppStrings.dijiChannel,
        AppStrings.dijiChannelDescription,
      ),
      DijiChannel.persistent => (
        DijiConfig.persistentChannelId,
        AppStrings.dijiPersistentChannel,
        AppStrings.dijiPersistentChannelDescription,
      ),
      DijiChannel.daily => (
        DijiConfig.dailyChannelId,
        AppStrings.dijiDailyChannel,
        AppStrings.dijiDailyChannelDescription,
      ),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        channelDescription: description,
        importance: Importance.high,
        priority: Priority.high,
        // Spec 037: the content is hidden on a locked screen (the system shows its own line).
        visibility: notice.channel == DijiChannel.classic ? null : NotificationVisibility.private,
        styleInformation: BigTextStyleInformation(notice.body),
        actions: [
          for (var i = 0; i < notice.actions.length; i++)
            // The app comes to the front, where the choice is carried out.
            AndroidNotificationAction(
              notice.actions[i].id,
              notice.labelAt(i),
              showsUserInterface: true,
            ),
        ],
      ),
    );
  }

  String _payload(DijiNotice notice) => notice.channel == DijiChannel.daily
      ? LocalNotifications.dijiDailyPayload
      : LocalNotifications.dijiPayload;

  @override
  Future<void> schedule(int id, DijiNotice notice, DateTime at) => _next(
    () => _local.plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
      title: notice.title,
      body: notice.body,
      payload: _payload(notice),
      notificationDetails: _details(notice),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    ),
  );

  @override
  Future<void> show(int id, DijiNotice notice) => _next(() async {
    await _local.plugin.cancel(id: id);
    await _local.plugin.show(
      id: id,
      title: notice.title,
      body: notice.body,
      payload: _payload(notice),
      notificationDetails: _details(notice),
    );
  });

  @override
  Future<void> cancelAll() => _next(() async {
    for (final id in {...DijiConfig.notificationIds, ...DijiConfig.ladderIds}) {
      await _local.plugin.cancel(id: id);
    }
  });

  static bool _ownsDaily(int id) => id >= DijiConfig.dailyFirstId && id <= DijiConfig.dailyLastId;

  @override
  Future<void> cancelDaily() => _next(() async {
    for (var id = DijiConfig.dailyFirstId; id <= DijiConfig.dailyLastId; id++) {
      await _local.plugin.cancel(id: id);
    }
  });

  @override
  Future<void> replaceDaily(List<DijiPlannedNotice> items) => _next(() async {
    for (final pending in await _local.plugin.pendingNotificationRequests()) {
      if (_ownsDaily(pending.id)) await _local.plugin.cancel(id: pending.id);
    }
    for (final item in items) {
      await _local.plugin.zonedSchedule(
        id: item.id,
        scheduledDate: tz.TZDateTime.from(item.at.toUtc(), tz.UTC),
        title: item.notice.title,
        body: item.notice.body,
        payload: _payload(item.notice),
        notificationDetails: _details(item.notice),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  });

  @override
  Future<Set<int>> activeIds() async {
    try {
      await _local.init();
      final active = await _local.plugin.getActiveNotifications();
      return {
        for (final item in active)
          if (item.id != null) item.id!,
      };
    } on Object {
      return const {};
    }
  }

  @override
  void listenForDailyTaps(void Function(DijiAction? action) onTap) {
    _local.onDailyTap = (actionId) => onTap(DijiAction.of(actionId));
    _local.init();
  }

  @override
  void listenForTaps(void Function(DijiAction? action) onTap) {
    _local.onDijiTap = (actionId) => onTap(DijiAction.of(actionId));
    _local.init();
  }

  @override
  Future<void> replacePlan(List<PlanReminder> plan) => _next(() async {
    for (final pending in await _local.plugin.pendingNotificationRequests()) {
      if (PlanReminders.owns(pending.id)) await _local.plugin.cancel(id: pending.id);
    }
    for (var i = 0; i < plan.length; i++) {
      final reminder = plan[i];
      await _local.plugin.zonedSchedule(
        id: PlanReminders.firstId + i,
        scheduledDate: tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
        title: AppStrings.planReminderTitle,
        body: reminder.body,
        payload: LocalNotifications.planPayload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _planChannelId,
            AppStrings.planReminderChannel,
            styleInformation: BigTextStyleInformation(reminder.body),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  });

  @override
  void listenForPlanTaps(void Function() onTap) {
    _local.onPlanTap = onTap;
    _local.init();
  }
}
