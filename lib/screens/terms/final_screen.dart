// 4.3 Cuối kỳ (spec 033 user story 2, DijiEnd board): enter the final score once, then see the
// result, what it earned (ADR-0018) and a remark taken from the saved sessions.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/goal_rewards.dart';
import '../../data/models/term.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../services/term_rules.dart';
import '../../theme/app_theme.dart';
import '../../widgets/diji/diji_view.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/ui/ui.dart';

class FinalScreen extends ConsumerStatefulWidget {
  const FinalScreen({required this.subjectId, super.key});

  final String subjectId;

  @override
  ConsumerState<FinalScreen> createState() => _FinalScreenState();
}

class _FinalScreenState extends ConsumerState<FinalScreen> {
  int? _score;
  bool _saving = false;

  Future<void> _save(int score) async {
    if (_saving) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.finalConfirmTitle),
        content: Text(AppStrings.finalConfirm(scoreText(score))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.close),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.finalSave),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _saving = true);
    await ref.read(termsProvider.notifier).enterFinal(widget.subjectId, score);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final term = ref
        .watch(termsProvider)
        .where((term) => term.subject(widget.subjectId) != null)
        .firstOrNull;
    final subject = term?.subject(widget.subjectId);
    final today = ref.watch(todayProvider);
    if (term == null || subject == null) {
      return const GoalPage(title: AppStrings.finalTitle, children: []);
    }
    final saved = subject.finalScore;
    if (saved != null) return _Result(term: term, subject: subject, score: saved);
    if (!TermRules.canEnterFinal(term, subject, today)) {
      return const GoalPage(title: AppStrings.finalTitle, children: []);
    }
    final score = _score ?? subject.target;

    return GoalPage(
      title: AppStrings.finalTitle,
      listKey: const ValueKey('final-list'),
      children: [
        const DijiBubble(AppStrings.finalSelfReported),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: Column(
            children: [
              Text(
                '${subject.name} · ${AppStrings.subjectTarget(scoreText(subject.target))}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              ScoreStepper(
                label: AppStrings.finalTitle,
                value: score,
                onChanged: (value) => setState(() => _score = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.finalSave,
          height: AppButton.compact,
          onPressed: _saving ? null : () => _save(score),
        ),
      ],
    );
  }
}

class _Result extends ConsumerWidget {
  const _Result({required this.term, required this.subject, required this.score});

  final Term term;
  final Subject subject;
  final int score;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sessions = ref.watch(allSessionsProvider);
    final today = ref.watch(todayProvider);
    final lines = GoalRewards.forTerm(
      term,
      sessions,
      today,
    ).where((line) => line.recordId == subject.id).toList();
    final total = lines.fold(0, (sum, line) => sum + line.pearls);
    final share = TermRules.planShare(sessions, subject, from: term.start, to: term.finalDate);
    final remark = TermRules.remark(
      sessions,
      habitId: subject.habitId,
      from: term.start,
      to: term.finalDate,
    );
    final target = scoreText(subject.target);
    final reached = score >= subject.target;

    (String, String) words(RewardKind kind) => switch (kind) {
      RewardKind.goalReached => (AppStrings.rewardReached, '${scoreText(score)} / $target'),
      RewardKind.goalNear => (AppStrings.rewardNear, AppStrings.rewardNearHint),
      RewardKind.planDone => (
        AppStrings.rewardPlan,
        AppStrings.subjectPlan(((share ?? 0) * 100).round()),
      ),
      RewardKind.studyCheckpoint => (AppStrings.rewardSteady, AppStrings.rewardPlanHint),
      RewardKind.midterm => (AppStrings.rewardMid, scoreText(subject.midScore ?? 0)),
      RewardKind.project || RewardKind.milestone => (AppStrings.rewardProject, subject.name),
    };
    final capped =
        lines.any((line) => line.pearls == 0) ||
        GoalRewards.forTerm(term, sessions, today).fold(0, (sum, line) => sum + line.pearls) >=
            GoalRewards.termCap;

    return GoalPage(
      title: AppStrings.finalTitle,
      listKey: const ValueKey('final-result-list'),
      children: [
        Center(
          child: ExcludeSemantics(
            child: DijiView(
              state: reached ? DijiState.cheer : DijiState.calm,
              width: AppGoals.dijiResult,
            ),
          ),
        ),
        Text(
          AppStrings.finalResult(subject.name, scoreText(score)),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          reached ? AppStrings.finalAbove(target) : AppStrings.finalBelow(target),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                if (line.pearls > 0)
                  RewardRow(
                    title: words(line.kind).$1,
                    hint: words(line.kind).$2,
                    pearls: line.pearls,
                  ),
              const Divider(),
              MergeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(AppStrings.finalTotal, style: theme.textTheme.titleMedium),
                    ),
                    PearlAmount(total, style: theme.textTheme.headlineSmall),
                  ],
                ),
              ),
              if (capped) Text(AppStrings.finalCapped, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.finalRemarkTitle,
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                remark == null
                    ? AppStrings.finalNoRemark
                    : AppStrings.finalRemark(switch (remark.time) {
                        StudyTime.morning => AppStrings.timeMorning,
                        StudyTime.afternoon => AppStrings.timeAfternoon,
                        StudyTime.evening => AppStrings.timeEvening,
                        StudyTime.night => AppStrings.timeNight,
                      }, remark.typicalMinutes),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.done,
          height: AppButton.compact,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
