// 3.5 Diji (spec 032 FR-002): every constant of the rules, in one place.
class DijiConfig {
  DijiConfig._();

  /// Minutes away before the first nudge: the choices and the default.
  static const List<int> thresholdChoices = [2, 5, 10];
  static const int defaultThreshold = 5;

  /// From one nudge to the next while still away.
  static const Duration interval = Duration(minutes: 5);

  /// Notifications in one session, at most.
  static const int maxPerSession = 3;

  /// Quiet hours by default, as minutes of the day: 22:00 to 07:00.
  static const int quietStart = 22 * 60;
  static const int quietEnd = 7 * 60;

  /// "Very late", as hours of the day: from 01:00 until before 05:00 Diji advises sleep.
  static const int lateFromHour = 1;
  static const int lateUntilHour = 5;

  /// The break offered by "Nghỉ".
  static const int breakMinutes = 5;

  /// The first small goal after coming back, in session time.
  static const Duration milestone = Duration(minutes: 5);

  /// How long the return sheet waits for a tapped notification action, which may arrive just
  /// after the app resumes.
  static const Duration actionGrace = Duration(milliseconds: 500);

  /// Notification ids (study reminders use ids below [reminderIdLimit]).
  static const List<int> notificationIds = [7001, 7002, 7003];
  static const int reminderIdLimit = 1000;
}
