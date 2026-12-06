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

  // Spec 037 (ADR-0021, ADR-0022): the persistent tone and the daily start nudges. Dizzy is the
  // mascot's display name; identifiers keep "diji" until a later rename.

  /// Tone Kiên trì: minutes after leaving for each of the five steps.
  static const List<int> ladderMinutes = [2, 5, 8, 12, 20];

  /// Ids of the five steps. Ladder notifications are capped per session and per day.
  static const List<int> ladderIds = [7001, 7002, 7003, 7004, 7005];
  static const int maxLadderPerSession = 5;
  static const int maxLadderPerDay = 8;

  /// Step 4 asks for this many minutes.
  static const int smallAskMinutes = 2;

  /// Swipes away in a row: the ladder goes back to Nhẹ nhàng (2), part B drops to one a day (3).
  static const int ladderSwipeLimit = 2;
  static const int dailySwipeLimit = 3;

  /// How long part B stays at one a day after [dailySwipeLimit] swipes.
  static const int lessDays = 7;

  /// Part B: at most two a day, the follow-up comes 60 minutes after the first.
  static const int maxDailyPerDay = 2;
  static const Duration followUp = Duration(minutes: 60);

  /// Part B plans this many days from the day the app is opened, so it stops by itself.
  static const int dailyHorizonDays = 3;

  /// The evening nudge is for a semester goal at most this many days away.
  static const int goalWindowDays = 14;

  /// The evening nudge time, as minutes of the day (19:00).
  static const int eveningMinute = 19 * 60;

  /// Send time chosen by the student when none was given: morning, afternoon, evening.
  static const List<int> sendMinuteChoices = [7 * 60 + 30, 15 * 60, 19 * 60];

  /// Ids of part B.
  static const int dailyFirstId = 7101;
  static const int dailyLastId = 7199;

  /// A reaction counts as "returned" within this many minutes (ladder) or "started" (part B).
  static const int ladderReturnMinutes = 10;
  static const int dailyStartMinutes = 60;

  /// Channels (a channel's importance cannot be raised later, so these are new ids).
  static const String persistentChannelId = 'diji_persistent';
  static const String dailyChannelId = 'diji_daily';

  /// "Xem thử": a sample arrives this long after the tap, the next steps this far apart.
  static const Duration previewDelay = Duration(seconds: 5);

  /// Ids of the sample notifications (outside every other range).
  static const int previewFirstId = 7901;

  /// Measurements kept on the phone, at most.
  static const int maxReactions = 200;
}
