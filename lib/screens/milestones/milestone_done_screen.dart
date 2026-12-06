// 4.4 Cột mốc hoàn thành (spec 033 user story 3, MilestoneDone board): the crowned Gret, the
// photo that stays on this phone and can be deleted, and the pearls earned. Signed-in students may
// ask a friend to confirm it and, on the day, show it off or keep it private (spec 034); nothing
// is sent without that choice.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/goal_rewards.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/term_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/friends/milestone_confirm.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/mascot/gret_view.dart';
import '../../widgets/ui/ui.dart';

class MilestoneDoneScreen extends ConsumerWidget {
  const MilestoneDoneScreen({required this.id, super.key});

  final String id;

  static const String _crown = 'coral_crown';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final all = ref.watch(milestonesProvider);
    final item = all.where((item) => item.id == id && item.isAchieved).firstOrNull;
    if (item == null) return const GoalPage(title: AppStrings.milestoneTitle, children: []);
    final photo = ref.read(milestoneRepositoryProvider).photo(id);
    final pearls = GoalRewards.forMilestones(all)
        .where((line) => line.recordId == id)
        .fold(0, (sum, line) => sum + line.pearls);
    final full = GoalRewards.valueOf(item);
    final crown = GretCornerCatalog.itemById(_crown)!;
    final signedIn = ref.watch(myUidProvider) != null;
    // The label "Vừa đạt một cột mốc" exists on the day it was achieved only.
    final canShowOff = signedIn && item.achievedAt == ref.watch(todayProvider);

    return GoalPage(
      title: AppStrings.milestoneTitle,
      listKey: const ValueKey('milestone-done-list'),
      children: [
        Center(
          child: GretView(
            state: GretState.cheer,
            width: AppGoals.gret,
            outfit: {crown.slot: crown.asset},
          ),
        ),
        Text(
          AppStrings.milestoneDoneKicker,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary),
        ),
        Text(
          AppStrings.milestoneDoneTitle(item.title),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        if (photo != null) ...[
          const SizedBox(height: AppSpacing.md),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: AppRadius.inputBorder,
                  child: Image.memory(
                    photo,
                    height: AppGoals.photoHeight,
                    fit: BoxFit.cover,
                    semanticLabel: AppStrings.milestonePhotoLabel,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: AppGoals.photoHeight,
                      child: Icon(AppIcons.photoLibrary),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(AppStrings.milestonePhotoKept, style: theme.textTheme.titleSmall),
                Text(
                  signedIn ? AppStrings.milestonePhotoUnsent : AppStrings.milestonePhotoLocal,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlassPillButton(
                  label: AppStrings.milestonePhotoDelete,
                  icon: AppIcons.delete,
                  onPressed: () async {
                    final notifier = ref.read(milestonesProvider.notifier);
                    final sure = await showConfirmDialog(
                      context,
                      title: AppStrings.milestonePhotoDelete,
                      message: AppStrings.milestonePhotoDeleteConfirm,
                      confirmLabel: AppStrings.milestonePhotoDelete,
                    );
                    if (sure) await notifier.deletePhoto(id);
                  },
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        GlassCard(
          child: RewardRow(
            title: AppStrings.milestoneRewardGot,
            hint: pearls < full ? AppStrings.milestoneOverCap : AppStrings.milestoneRewardCap,
            pearls: pearls,
          ),
        ),
        if (signedIn) ...[const SizedBox(height: AppSpacing.md), MilestoneConfirm(item)],
        const SizedBox(height: AppSpacing.md),
        if (canShowOff) ...[
          GradientPillButton(
            label: AppStrings.showOffMilestone,
            height: AppButton.compact,
            onPressed: () => context.push(AppRoutes.friendsPostMilestone(id)),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassPillButton(label: AppStrings.keepPrivate, onPressed: () => context.pop()),
        ] else
          GradientPillButton(
            label: AppStrings.done,
            height: AppButton.compact,
            onPressed: () => context.pop(),
          ),
      ],
    );
  }
}
