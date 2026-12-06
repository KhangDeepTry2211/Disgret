// 5.3 Web constants (spec 038): one place for sizes, breakpoints and motion timings of the web
// shell. Away thresholds join this file in phase 3 (FR-025).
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

  /// The pill's label slides open in 220 ms, its fade takes 160 ms.
  static const Duration navLabelDuration = Duration(milliseconds: 220);
  static const Duration navLabelFade = Duration(milliseconds: 160);

  /// Colour change of the nav background.
  static const Duration navColorDuration = Duration(milliseconds: 150);

  /// The expanding circle of the theme toggle.
  static const Duration themeRevealDuration = Duration(milliseconds: 520);

  /// Strong ease-out used by the boards: cubic-bezier(.23, 1, .32, 1).
  static const Curve ease = Cubic(0.23, 1, 0.32, 1);
}
