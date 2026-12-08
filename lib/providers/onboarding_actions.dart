// 5.1 What finishing the introduction saves, shared by the phone's screen and the web's (spec 038
// phase 8): the first goal with its daily task, then the profile, which marks it as done.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/reel_preferences.dart';
import '../data/models/user_profile.dart';
import 'app_providers.dart';

/// The first goal and the task that serves it each day.
class FirstGoal {
  const FirstGoal({
    required this.title,
    required this.reason,
    required this.habit,
    required this.minutes,
    required this.startTime,
  });

  final String title;
  final String reason;
  final String habit;
  final int minutes;

  /// "HH:mm".
  final String startTime;
}

/// Saves the answers. The profile goes last: a page closed half-way asks again next time.
Future<void> saveOnboarding(
  WidgetRef ref, {
  required QuizAnswers answers,
  required int reelLength,
  required String name,
  FirstGoal? goal,
}) async {
  if (goal != null) {
    final saved = await ref
        .read(goalsProvider.notifier)
        .add(title: goal.title.trim(), reason: goal.reason.trim());
    await ref
        .read(habitsProvider.notifier)
        .add(
          goalId: saved.id,
          name: goal.habit.trim(),
          minMinutesPerDay: goal.minutes,
          startTime: goal.startTime,
        );
    await ref.read(profileRepositoryProvider).saveDailyMinutesGoal(goal.minutes);
  }
  await ref
      .read(profileProvider.notifier)
      .completeOnboarding(
        UserProfile(
          motivationTypes: ReelPreferences.fromAnswers(answers).motivationTypes,
          quizAnswers: Map.of(answers),
          preferredReelLength: reelLength,
          // Seeing the introduction again must not turn demo mode off.
          demoMode: ref.read(profileProvider)?.demoMode ?? false,
          displayName: UserProfile.cleanName(name),
        ),
      );
}
