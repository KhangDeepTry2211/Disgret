// 4.3 Mục tiêu học kỳ (spec 033, data-model.md): a term and its subjects, kept on the phone.
// Scores are whole tenths (75 is 7.5) so that no rounding error decides a reward.
import '../date_utils.dart';

enum StudyLevel { highSchool, university }

/// A date stored as `yyyy-MM-dd`; null for anything unreadable.
DateTime? readDate(Object? raw) {
  final parsed = raw is String ? DateTime.tryParse(raw) : null;
  return parsed == null ? null : dateOnly(parsed);
}

String? writeDate(DateTime? date) => date == null
    ? null
    : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.previous,
    required this.target,
    this.midWeight = defaultMidWeight,
    this.habitId,
    this.daysPerWeek = defaultDaysPerWeek,
    this.minutesPerDay = defaultMinutesPerDay,
    this.projectDate,
    this.projectDoneAt,
    this.midScore,
    this.midAt,
    this.loweredAt,
    this.finalScore,
    this.finalAt,
  });

  factory Subject.fromMap(Map<String, dynamic> map) {
    int within(Object? value, int low, int high, int fallback) =>
        value is int && value >= low && value <= high ? value : fallback;
    int? score(Object? value) => value is int && value >= 0 && value <= maxScore ? value : null;
    return Subject(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      previous: within(map['previous'], 0, maxScore, 0),
      target: within(map['target'], 0, maxScore, 0),
      midWeight: within(map['midWeight'], 10, 90, defaultMidWeight),
      habitId: map['habitId'] as String?,
      daysPerWeek: within(map['daysPerWeek'], 1, 7, defaultDaysPerWeek),
      minutesPerDay: within(map['minutesPerDay'], 1, 600, defaultMinutesPerDay),
      projectDate: readDate(map['projectDate']),
      projectDoneAt: readDate(map['projectDoneAt']),
      midScore: score(map['midScore']),
      midAt: readDate(map['midAt']),
      loweredAt: readDate(map['loweredAt']),
      finalScore: score(map['finalScore']),
      finalAt: readDate(map['finalAt']),
    );
  }

  /// 10.0 on the 10-point scale.
  static const int maxScore = 100;
  static const int defaultMidWeight = 40;
  static const int defaultDaysPerWeek = 5;
  static const int defaultMinutesPerDay = 30;

  final String id;
  final String name;
  final int previous;

  /// The target in force; lowering it at midterm replaces it.
  final int target;

  /// The midterm's share of the final score, in percent.
  final int midWeight;

  /// The habit whose sessions measure the study plan.
  final String? habitId;
  final int daysPerWeek;
  final int minutesPerDay;
  final DateTime? projectDate;
  final DateTime? projectDoneAt;
  final int? midScore;
  final DateTime? midAt;
  final DateTime? loweredAt;
  final int? finalScore;
  final DateTime? finalAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'previous': previous,
    'target': target,
    'midWeight': midWeight,
    'habitId': habitId,
    'daysPerWeek': daysPerWeek,
    'minutesPerDay': minutesPerDay,
    'projectDate': writeDate(projectDate),
    'projectDoneAt': writeDate(projectDoneAt),
    'midScore': midScore,
    'midAt': writeDate(midAt),
    'loweredAt': writeDate(loweredAt),
    'finalScore': finalScore,
    'finalAt': writeDate(finalAt),
  };

  Subject copyWith({
    int? target,
    DateTime? projectDoneAt,
    int? midScore,
    DateTime? midAt,
    DateTime? loweredAt,
    int? finalScore,
    DateTime? finalAt,
  }) => Subject(
    id: id,
    name: name,
    previous: previous,
    target: target ?? this.target,
    midWeight: midWeight,
    habitId: habitId,
    daysPerWeek: daysPerWeek,
    minutesPerDay: minutesPerDay,
    projectDate: projectDate,
    projectDoneAt: projectDoneAt ?? this.projectDoneAt,
    midScore: midScore ?? this.midScore,
    midAt: midAt ?? this.midAt,
    loweredAt: loweredAt ?? this.loweredAt,
    finalScore: finalScore ?? this.finalScore,
    finalAt: finalAt ?? this.finalAt,
  );
}

class Term {
  const Term({
    required this.id,
    required this.level,
    required this.createdAt,
    required this.start,
    required this.end,
    required this.midtermDate,
    required this.finalDate,
    this.subjects = const [],
  });

  factory Term.fromMap(Map<String, dynamic> map) {
    final start = readDate(map['start'])!;
    final end = readDate(map['end']) ?? start;
    return Term(
      id: map['id'] as String,
      level: StudyLevel.values.asNameMap()[map['level']] ?? StudyLevel.university,
      createdAt: readDate(map['createdAt']) ?? start,
      start: start,
      end: end,
      midtermDate: readDate(map['midtermDate']) ?? end,
      finalDate: readDate(map['finalDate']) ?? end,
      subjects: [
        for (final subject in map['subjects'] as List<dynamic>? ?? const [])
          Subject.fromMap(Map<String, dynamic>.from(subject as Map)),
      ],
    );
  }

  final String id;
  final StudyLevel level;
  final DateTime createdAt;
  final DateTime start;
  final DateTime end;
  final DateTime midtermDate;
  final DateTime finalDate;
  final List<Subject> subjects;

  /// Every subject has its final score.
  bool get isFinished =>
      subjects.isNotEmpty && subjects.every((subject) => subject.finalScore != null);

  Subject? subject(String id) => subjects.where((subject) => subject.id == id).firstOrNull;

  Term withSubjects(List<Subject> subjects) => Term(
    id: id,
    level: level,
    createdAt: createdAt,
    start: start,
    end: end,
    midtermDate: midtermDate,
    finalDate: finalDate,
    subjects: subjects,
  );

  /// This term with [subject] replacing the one with the same id.
  Term replacing(Subject subject) =>
      withSubjects([for (final old in subjects) old.id == subject.id ? subject : old]);

  Map<String, dynamic> toMap() => {
    'id': id,
    'level': level.name,
    'createdAt': writeDate(createdAt),
    'start': writeDate(start),
    'end': writeDate(end),
    'midtermDate': writeDate(midtermDate),
    'finalDate': writeDate(finalDate),
    'subjects': [for (final subject in subjects) subject.toMap()],
  };
}
