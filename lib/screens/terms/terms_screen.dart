// 4.3 Mục tiêu học kỳ (spec 033): the current term with what can be done for each subject, the
// terms gone by and the way to start one.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/goal_rewards.dart';
import '../../data/models/term.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../router/app_router.dart';
import '../../services/term_rules.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/ui/ui.dart';

class TermsScreen extends ConsumerWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final terms = ref.watch(termsProvider);
    final today = ref.watch(todayProvider);
    // Open: not every subject has its final score and the term has not ended.
    final current = terms
        .where((term) => !term.isFinished && !term.end.isBefore(today))
        .firstOrNull;
    // An ended term with scores still to enter stays on top until they are in.
    final shown = current ?? terms.where((term) => !term.isFinished).firstOrNull;
    final past = [
      for (final term in terms)
        if (term != shown) term,
    ];

    return GoalPage(
      title: AppStrings.termTitle,
      listKey: const ValueKey('terms-list'),
      children: [
        if (shown == null) const DijiBubble(AppStrings.termEmpty),
        if (shown != null) ..._term(context, ref, shown, today),
        if (current == null) ...[
          const SizedBox(height: AppSpacing.md),
          GradientPillButton(
            label: AppStrings.termStart,
            trailingIcon: AppIcons.arrowForward,
            height: AppButton.compact,
            onPressed: () => context.push(AppRoutes.termNew),
          ),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(AppStrings.termPast, style: theme.textTheme.titleMedium),
          for (final term in past) ..._term(context, ref, term, today),
        ],
      ],
    );
  }

  List<Widget> _term(BuildContext context, WidgetRef ref, Term term, DateTime today) {
    final theme = Theme.of(context);
    return [
      const SizedBox(height: AppSpacing.sm),
      Text(
        AppStrings.termRange(dateText(term.start), dateText(term.end)),
        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      for (final subject in term.subjects) ...[
        const SizedBox(height: AppSpacing.sm),
        _SubjectCard(term: term, subject: subject, today: dateOnly(today)),
      ],
    ];
  }
}

class _SubjectCard extends ConsumerWidget {
  const _SubjectCard({required this.term, required this.subject, required this.today});

  final Term term;
  final Subject subject;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sessions = ref.watch(allSessionsProvider);
    final notifier = ref.read(termsProvider.notifier);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final earned = GoalRewards.forTerm(
      term,
      sessions,
      today,
    ).where((line) => line.recordId == subject.id).fold(0, (total, line) => total + line.pearls);
    final until = today.isBefore(term.finalDate) ? today : term.finalDate;
    final share = TermRules.planShare(sessions, subject, from: term.start, to: until);
    final mid = subject.midScore;
    final last = subject.finalScore;

    Widget action(String label, VoidCallback? onPressed) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: GlassPillButton(label: label, onPressed: onPressed),
    );

    return GlassCard(
      key: ValueKey('term-subject-${subject.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(subject.name, style: theme.textTheme.titleMedium)),
              if (GoalRewards.canRemove(term, subject, sessions, today))
                RoundIconButton(
                  icon: AppIcons.delete,
                  tooltip: AppStrings.termRemoveSubject,
                  onPressed: () async {
                    final sure = await showConfirmDialog(
                      context,
                      title: AppStrings.subjectRemoveConfirm,
                      message: subject.name,
                      confirmLabel: AppStrings.termRemoveSubject,
                    );
                    if (sure) await notifier.removeSubject(subject.id);
                  },
                ),
            ],
          ),
          Text(
            [
              AppStrings.subjectTarget(scoreText(subject.target)),
              if (mid != null) AppStrings.subjectMid(scoreText(mid)),
              if (last != null) AppStrings.subjectFinal(scoreText(last)),
            ].join(' · '),
            style: muted,
          ),
          Text(
            share == null ? AppStrings.termNoHabit : AppStrings.subjectPlan((share * 100).round()),
            style: muted,
          ),
          // Spec 033 edge case: a deleted habit takes no new study days.
          if (subject.habitId != null &&
              !ref.watch(habitsProvider).any((habit) => habit.id == subject.habitId))
            Text(AppStrings.subjectHabitGone, style: muted),
          if (subject.projectDoneAt != null) Text(AppStrings.subjectProjectMarked, style: muted),
          if (earned > 0)
            Text(
              AppStrings.subjectEarned(earned),
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.secondary),
            ),
          if (TermRules.canMarkProject(term, subject, today))
            action(AppStrings.subjectProjectDone, () => notifier.markProjectDone(subject.id)),
          if (mid == null && last == null)
            today.isBefore(term.midtermDate)
                ? action(AppStrings.subjectMidFrom(dateText(term.midtermDate)), null)
                : action(
                    AppStrings.subjectEnterMid,
                    () => context.push(AppRoutes.termMidterm(subject.id)),
                  ),
          if (last != null)
            action(AppStrings.subjectSeeResult, () => context.push(AppRoutes.termFinal(subject.id)))
          else if (TermRules.canEnterFinal(term, subject, today))
            action(
              AppStrings.subjectEnterFinal,
              () => context.push(AppRoutes.termFinal(subject.id)),
            )
          else if (mid != null)
            action(AppStrings.subjectFinalFrom(dateText(term.finalDate)), null),
        ],
      ),
    );
  }
}
