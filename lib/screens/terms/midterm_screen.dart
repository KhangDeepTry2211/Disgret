// 4.3 Giữa kỳ (spec 033 user story 2, DijiMid board): the midterm score, what the final still has
// to be, and the choice to keep or lower the target. A lowered target counts in full.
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

class MidtermScreen extends ConsumerStatefulWidget {
  const MidtermScreen({required this.subjectId, super.key});

  final String subjectId;

  @override
  ConsumerState<MidtermScreen> createState() => _MidtermScreenState();
}

class _MidtermScreenState extends ConsumerState<MidtermScreen> {
  int? _score;
  bool _saving = false;

  Future<void> _save({int? newTarget}) async {
    final score = _score;
    if (_saving || score == null) return;
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    await ref
        .read(termsProvider.notifier)
        .enterMidterm(widget.subjectId, score, newTarget: newTarget);
    if (mounted) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final term = ref
        .watch(termsProvider)
        .where((term) => term.subject(widget.subjectId) != null)
        .firstOrNull;
    final subject = term?.subject(widget.subjectId);
    final today = ref.watch(todayProvider);
    if (term == null ||
        subject == null ||
        (!_saving && !TermRules.canEnterMidterm(term, subject, today))) {
      return const GoalPage(title: AppStrings.midTitle, children: []);
    }
    final score = _score ?? subject.target;
    final entered = _score != null;
    final target = scoreText(subject.target);
    final need = TermRules.neededFinal(
      mid: score,
      target: subject.target,
      midWeight: subject.midWeight,
    );
    final lower = TermRules.lowerTarget(
      mid: score,
      target: subject.target,
      midWeight: subject.midWeight,
    );
    final reachable = need <= Subject.maxScore;
    final message = need == 0
        ? AppStrings.midSecured(target)
        : reachable
        ? AppStrings.midNeed(target, scoreText(need))
        : AppStrings.midOutOfReach(
            target,
            scoreText(TermRules.reachable(mid: score, midWeight: subject.midWeight)),
          );

    return GoalPage(
      title: AppStrings.midTitle,
      listKey: const ValueKey('midterm-list'),
      children: [
        DijiBubble(
          entered ? message : AppStrings.midLock,
          state: entered && score < subject.target ? DijiState.alert : DijiState.calm,
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${subject.name} · ${AppStrings.subjectTarget(target)}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: ScoreStepper(
                  label: AppStrings.midScore,
                  value: score,
                  onChanged: (value) => setState(() => _score = value),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GradientProgressBar(value: score / Subject.maxScore, height: AppGoals.bar),
              const SizedBox(height: AppSpacing.sm),
              if (entered) Text(message, style: theme.textTheme.bodyMedium),
              Text(
                AppStrings.midAssume(subject.midWeight),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.midRewards, style: theme.textTheme.labelLarge),
              RewardRow(
                title: AppStrings.rewardReached,
                hint: AppStrings.rewardReachedHint(target),
                pearls: GoalRewards.reached,
              ),
              const RewardRow(
                title: AppStrings.rewardNear,
                hint: AppStrings.rewardNearHint,
                pearls: GoalRewards.near,
              ),
              const RewardRow(
                title: AppStrings.rewardPlan,
                hint: AppStrings.rewardPlanHint,
                pearls: GoalRewards.planDone,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.midKeep(target),
          icon: AppIcons.keepTarget,
          height: AppButton.compact,
          onPressed: entered && !_saving ? _save : null,
        ),
        if (entered && lower != null && score < subject.target) ...[
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          GlassPillButton(
            label: AppStrings.midLower(scoreText(lower)),
            icon: AppIcons.lowerTarget,
            onPressed: _saving ? null : () => _save(newTarget: lower),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.midLowerHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
