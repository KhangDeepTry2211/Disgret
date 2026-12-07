// 5.3 Web constants (spec 038): one place for sizes, breakpoints and motion timings of the web
// shell, and the away thresholds of Dizzy's return (FR-025).
import 'package:flutter/animation.dart';

class WebConfig {
  WebConfig._();

  /// Below this width the pill nav becomes a bottom bar and columns stack.
  static const double narrowBreakpoint = 900;

  /// The content never grows past this width.
  static const double contentMaxWidth = 1440;

  /// Press feedback (Emil rule): scale to .97 in 160 ms.
  static const double pressScale = 0.97;
  static const Duration pressDuration = Duration(milliseconds: 160);

  /// Between the steps of the first run: a rare, one-time path.
  static const Duration stepDuration = Duration(milliseconds: 240);

  /// A single-choice answer stays marked this long before the next question.
  static const Duration answerHold = Duration(milliseconds: 260);

  /// Minutes offered for a study session.
  static const List<int> focusMinutes = [15, 25, 45, 60];

  /// The pill's label slides open in 220 ms, its fade takes 160 ms.
  static const Duration navLabelDuration = Duration(milliseconds: 220);
  static const Duration navLabelFade = Duration(milliseconds: 160);

  /// Colour change of the nav background.
  static const Duration navColorDuration = Duration(milliseconds: 150);

  /// The expanding circle of the theme toggle.
  static const Duration themeRevealDuration = Duration(milliseconds: 520);

  // ---------- Away from the Focus tab (FR-025) ----------
  // The numbers can be lowered for one run, to try a level without waiting:
  // --dart-define=AWAY_ANGRY_SECONDS=40 (also AWAY_GRACE_, AWAY_ANNOYED_ and AWAY_NOTIFY_SECONDS).

  /// An absence up to this long shows nothing on return.
  static const Duration awayGrace = Duration(
    seconds: int.fromEnvironment('AWAY_GRACE_SECONDS', defaultValue: 20),
  );

  /// Below this Dizzy is surprised; from here on, annoyed.
  static const Duration awayAnnoyedFrom = Duration(
    seconds: int.fromEnvironment('AWAY_ANNOYED_SECONDS', defaultValue: 60),
  );

  /// Longer than this Dizzy is angry.
  static const Duration awayAngryAfter = Duration(
    seconds: int.fromEnvironment('AWAY_ANGRY_SECONDS', defaultValue: 300),
  );

  /// The one browser notification, if the student allowed it (a proposal, not fixed by FR-025).
  static const Duration awayNotifyAfter = Duration(
    seconds: int.fromEnvironment('AWAY_NOTIFY_SECONDS', defaultValue: 120),
  );

  /// The return overlay: the exit is quicker than the entrance.
  static const Duration returnEnter = Duration(milliseconds: 240);
  static const Duration returnExit = Duration(milliseconds: 150);

  /// Dizzy grows in from here, never from nothing.
  static const double returnFromScale = 0.92;

  /// Strong ease-out used by the boards: cubic-bezier(.23, 1, .32, 1).
  static const Curve ease = Cubic(0.23, 1, 0.32, 1);
}
