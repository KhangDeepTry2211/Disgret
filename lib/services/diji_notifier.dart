// 3.5 Diji's notifications (spec 032, contracts/diji.md): show now, set an inexact alarm as the
// fallback, cancel. No-op where there are no Android notifications.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/models/diji_settings.dart';
import '../l10n/app_strings.dart';
import 'diji_config.dart';
import 'diji_rules.dart';
import 'local_notifications.dart';
import 'plan_reminders.dart';

/// The buttons a Diji notification can carry.
enum DijiAction {
  study('diji_study', AppStrings.dijiActionStudy),
  rest('diji_break', AppStrings.dijiActionBreak),
  clip('diji_clip', AppStrings.dijiActionClip),
  open('diji_open', AppStrings.dijiActionOpen);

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

/// The words and buttons of one nudge.
class DijiNotice {
  const DijiNotice({required this.title, required this.body, required this.actions});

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

  NotificationDetails _details(DijiNotice notice) => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      AppStrings.dijiChannel,
      channelDescription: AppStrings.dijiChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(notice.body),
      actions: [
        for (final action in notice.actions)
          // The app comes to the front, where the choice is carried out.
          AndroidNotificationAction(action.id, action.label, showsUserInterface: true),
      ],
    ),
  );

  @override
  Future<void> schedule(int id, DijiNotice notice, DateTime at) => _next(
    () => _local.plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
      title: notice.title,
      body: notice.body,
      payload: LocalNotifications.dijiPayload,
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
      payload: LocalNotifications.dijiPayload,
      notificationDetails: _details(notice),
    );
  });

  @override
  Future<void> cancelAll() => _next(() async {
    for (final id in DijiConfig.notificationIds) {
      await _local.plugin.cancel(id: id);
    }
  });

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
