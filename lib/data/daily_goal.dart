// 5.1 The daily minutes goal (spec 038): set with the first goal or in Cài đặt, drawn as the goal
// line of the focus charts.

/// Shown while the student has set none.
const int defaultDailyMinutes = 60;

/// A day has 1440 minutes.
const int maxDailyMinutes = 1440;

/// The goal written as [text], or null when it is not a whole number of minutes in a day.
int? parseDailyMinutes(String text) {
  final minutes = int.tryParse(text.trim());
  return minutes == null || minutes < 1 || minutes > maxDailyMinutes ? null : minutes;
}
