// 3.5 Diji's reminders before a date (spec 033 user story 4): three days before a midterm, a
// final, a project date or a milestone's due date. At most one a day, in the daytime only.
import '../data/date_utils.dart';
import '../data/models/diji_settings.dart';
import '../data/models/milestone.dart';
import '../data/models/term.dart';
import '../l10n/app_strings.dart';
import 'diji_rules.dart';
import 'term_rules.dart';

class PlanReminder {
  const PlanReminder({required this.at, required this.body});

  final DateTime at;
  final String body;

  @override
  bool operator ==(Object other) => other is PlanReminder && other.at == at && other.body == body;

  @override
  int get hashCode => Object.hash(at, body);

  @override
  String toString() => 'PlanReminder($at, $body)';
}

class PlanReminders {
  const PlanReminders._();

  /// Notification ids kept for these reminders; study reminders and nudges use other ranges.
  static const int firstId = 8000;
  static const int limit = 100;

  static bool owns(int id) => id >= firstId && id < firstId + limit;

  /// 18:00 first, then the other daytime hours when the quiet hours cover it.
  static const List<int> _hours = [18, 17, 16, 15, 14, 13, 12, 11, 10, 9, 8, 19, 20, 7];

  /// The reminders still ahead of [now], soonest first.
  static List<PlanReminder> plan({
    required List<Term> terms,
    required List<Milestone> milestones,
    required DijiSettings settings,
    required DateTime now,
  }) {
    if (!settings.enabled || !settings.planReminders) return const [];

    final days = <DateTime, List<String>>{};
    void add(DateTime date, String item) {
      final day = dateOnly(DateTime(date.year, date.month, date.day - TermRules.leadDays));
      (days[day] ??= []).add(item);
    }

    for (final term in terms) {
      for (final subject in term.subjects) {
        if (subject.finalScore != null) continue;
        if (subject.midScore == null) {
          add(term.midtermDate, AppStrings.planReminderMid(subject.name));
        }
        add(term.finalDate, AppStrings.planReminderFinal(subject.name));
        final project = subject.projectDate;
        if (project != null && subject.projectDoneAt == null) {
          add(project, AppStrings.planReminderProject(subject.name));
        }
      }
    }
    for (final milestone in milestones) {
      if (!milestone.isAchieved) add(milestone.due, milestone.title);
    }

    final direct = settings.tone == DijiTone.direct;
    final result = <PlanReminder>[];
    for (final day in days.keys.toList()..sort()) {
      final at = _timeOn(day, settings);
      if (at == null || !at.isAfter(now)) continue;
      result.add(PlanReminder(at: at, body: AppStrings.planReminderBody(days[day]!, direct)));
      if (result.length == limit) break;
    }
    return result;
  }

  /// Null when the quiet hours cover the whole daytime: then nothing is sent.
  static DateTime? _timeOn(DateTime day, DijiSettings settings) {
    for (final hour in _hours) {
      final at = DateTime(day.year, day.month, day.day, hour);
      if (!DijiRules.isQuiet(settings, at)) return at;
    }
    return null;
  }
}
