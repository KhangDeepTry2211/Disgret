// 2.2 + 3.5 The one local notification plugin (spec 032 research R3). The plugin keeps a single tap
// callback, so study reminders and Diji share it; taps are told apart by their payload.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotifications {
  LocalNotifications._();

  static final LocalNotifications shared = LocalNotifications._();

  /// White silhouette in android/app/src/main/res/drawable (status bar icons are one colour).
  static const String _smallIcon = 'ic_stat_gret';

  /// Payload of every Diji notification.
  static const String dijiPayload = 'diji';

  /// Payload of Dizzy's daily start nudges (spec 037, ADR-0022).
  static const String dijiDailyPayload = 'diji_daily';

  /// Payload of Diji's reminders before a date (spec 033).
  static const String planPayload = 'diji_plan';

  final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  /// A study reminder was tapped.
  void Function()? onReminderTap;

  /// A Diji notification or one of its buttons was tapped; null is the notification itself.
  void Function(String? actionId)? onDijiTap;

  /// A daily start nudge or one of its buttons was tapped (spec 037).
  void Function(String? actionId)? onDailyTap;

  /// A reminder before a date was tapped.
  void Function()? onPlanTap;

  Future<void> init() => _ready ??= plugin
      .initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings(_smallIcon)),
        onDidReceiveNotificationResponse: (response) {
          if (response.payload == dijiPayload) {
            onDijiTap?.call(response.actionId);
          } else if (response.payload == dijiDailyPayload) {
            onDailyTap?.call(response.actionId);
          } else if (response.payload == planPayload) {
            onPlanTap?.call();
          } else {
            onReminderTap?.call();
          }
        },
      )
      .then((_) {});
}
