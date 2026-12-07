// 5.1 First run on the web (spec 038 phase 8): the order of the steps and the answers not saved yet.
// The questions, the profile and the save step are the phone's. The keys below stay in this
// browser: they are not on the SyncScope allow-list, and sign-out removes them.
import 'package:hive/hive.dart';

import '../../data/hive_boxes.dart';
import '../../data/models/habit.dart';
import '../../data/models/reel_preferences.dart';
import '../../data/models/user_profile.dart';
import '../../data/motivation_quiz.dart';

/// The four stages the progress bar names.
enum WebStage { welcome, goal, motivation, plan }

enum WebStepKind {
  welcome(WebStage.welcome),
  goal(WebStage.goal),
  question(WebStage.motivation),
  reelLength(WebStage.motivation),
  plan(WebStage.plan);

  const WebStepKind(this.stage);

  final WebStage stage;
}

class WebStep {
  const WebStep(this.kind, [this.question]);

  final WebStepKind kind;
  final QuizQuestion? question;

  /// Stable name kept in the draft.
  String get id => question?.id ?? kind.name;

  /// The goal page is left out for a student who already has a goal, as on the phone.
  static List<WebStep> all({required bool needsGoal}) => [
    const WebStep(WebStepKind.welcome),
    if (needsGoal) const WebStep(WebStepKind.goal),
    for (final question in coreQuestions) WebStep(WebStepKind.question, question),
    const WebStep(WebStepKind.reelLength),
    const WebStep(WebStepKind.plan),
  ];
}

class WebOnboardingDraft {
  WebOnboardingDraft({
    this.step = '',
    this.name = '',
    this.goalTitle = '',
    this.goalReason = '',
    this.habit = '',
    this.minutes = 25,
    this.startTime = Habit.defaultReminderTime,
    this.goalLater = false,
    QuizAnswers? answers,
    this.reelLength = UserProfile.defaultReelLength,
  }) : answers = answers ?? {};

  /// The lengths the phone offers.
  static const List<int> reelLengths = [15, 30, 60];

  String step;
  String name;
  String goalTitle;
  String goalReason;
  String habit;
  int minutes;

  /// "HH:mm".
  String startTime;

  /// "Để sau" on the goal page: nothing of it is saved.
  bool goalLater;
  final QuizAnswers answers;
  int reelLength;

  bool get hasGoal =>
      !goalLater && [goalTitle, goalReason, habit].every((text) => text.trim().isNotEmpty);

  Map<String, dynamic> toMap() => {
    'step': step,
    'name': name,
    'goalTitle': goalTitle,
    'goalReason': goalReason,
    'habit': habit,
    'minutes': minutes,
    'startTime': startTime,
    'goalLater': goalLater,
    'answers': answers,
    'reelLength': reelLength,
  };

  factory WebOnboardingDraft.fromMap(Map<String, dynamic> map) {
    String text(String key, [String byDefault = '']) {
      final value = map[key];
      return value is String ? value : byDefault;
    }

    int number(String key, int byDefault) {
      final value = map[key];
      return value is int ? value : byDefault;
    }

    final time = text('startTime');
    return WebOnboardingDraft(
      step: text('step'),
      name: text('name'),
      goalTitle: text('goalTitle'),
      goalReason: text('goalReason'),
      habit: text('habit'),
      minutes: number('minutes', 25),
      startTime: RegExp(r'^\d\d:\d\d$').hasMatch(time) ? time : Habit.defaultReminderTime,
      goalLater: map['goalLater'] == true,
      answers: {...ReelPreferences.answersFromMap(map['answers'])},
      reelLength: number('reelLength', UserProfile.defaultReelLength),
    );
  }
}

class WebOnboardingRepository {
  static const String _draftKey = 'web_onboarding_draft';
  static const String _skippedKey = 'web_onboarding_skipped';
  static const String _cardHiddenKey = 'web_onboarding_card_hidden';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  WebOnboardingDraft? get draft {
    final value = _box.get(_draftKey);
    return value is Map ? WebOnboardingDraft.fromMap(Map<String, dynamic>.from(value)) : null;
  }

  Future<void> saveDraft(WebOnboardingDraft draft) => _box.put(_draftKey, draft.toMap());

  Future<void> clearDraft() => _box.delete(_draftKey);

  bool get skipped => _box.get(_skippedKey) == true;

  Future<void> setSkipped() => _box.put(_skippedKey, true);

  /// The reminder card of Trang chủ was closed; opening the setup from Cài đặt brings it back.
  bool get cardHidden => _box.get(_cardHiddenKey) == true;

  Future<void> hideCard() => _box.put(_cardHiddenKey, true);

  Future<void> showCard() => _box.delete(_cardHiddenKey);
}
