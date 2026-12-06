// 4.4 Cột mốc đời thật (spec 033 user story 3, Milestones board): what the student pursues and
// has achieved. No friend confirmation and no sharing (they need a server).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/goal_rewards.dart';
import '../../data/models/milestone.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/ui/ui.dart';

IconData milestoneIcon(MilestoneCategory category) => switch (category) {
  MilestoneCategory.study => AppIcons.milestoneStudy,
  MilestoneCategory.health => AppIcons.milestoneHealth,
  MilestoneCategory.work => AppIcons.milestoneWork,
  MilestoneCategory.personal => AppIcons.milestonePersonal,
};

String milestoneCategoryName(MilestoneCategory category) => switch (category) {
  MilestoneCategory.study => AppStrings.milestoneStudy,
  MilestoneCategory.health => AppStrings.milestoneHealth,
  MilestoneCategory.work => AppStrings.milestoneWork,
  MilestoneCategory.personal => AppStrings.milestonePersonal,
};

class MilestonesScreen extends ConsumerStatefulWidget {
  const MilestonesScreen({super.key});

  @override
  ConsumerState<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends ConsumerState<MilestonesScreen> {
  bool _achieved = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = ref.watch(milestonesProvider);
    final shown = all.where((item) => item.isAchieved == _achieved).toList();

    return GoalPage(
      title: AppStrings.milestoneTitle,
      listKey: const ValueKey('milestones-list'),
      actions: [
        RoundIconButton(
          icon: AppIcons.add,
          tooltip: AppStrings.milestoneAdd,
          variant: RoundIconVariant.primary,
          onPressed: () => context.push(AppRoutes.milestoneNew),
        ),
      ],
      children: [
        Text(
          AppStrings.milestoneIntro,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        PillSegments<bool>(
          options: const [
            (false, AppStrings.milestonePursuing),
            (true, AppStrings.milestoneAchievedTab),
          ],
          selected: _achieved,
          onSelected: (achieved) => setState(() => _achieved = achieved),
        ),
        if (shown.isEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          DijiBubble(_achieved ? AppStrings.milestoneNoneAchieved : AppStrings.milestoneNone),
        ],
        for (final item in shown) ...[
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          _MilestoneCard(item),
        ],
      ],
    );
  }
}

class _MilestoneCard extends ConsumerWidget {
  const _MilestoneCard(this.item);

  final Milestone item;

  /// Asks how to confirm, then saves and shows the celebration.
  Future<void> _achieve(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final pick = ref.read(photoPickerProvider);
    final notifier = ref.read(milestonesProvider.notifier);
    final choice = await showAppBottomSheet<_Confirm>(
      context,
      builder: (_) => _ConfirmSheet(wantsPhoto: item.wantsPhoto),
    );
    if (choice == null) return;
    Uint8List? photo;
    if (choice != _Confirm.plain) {
      try {
        photo = await pick(choice == _Confirm.camera ? PhotoFrom.camera : PhotoFrom.library);
      } on Object catch (error) {
        debugPrint('Cột mốc: no photo ($error)');
        messenger.showSnackBar(const SnackBar(content: Text(AppStrings.milestonePhotoFailed)));
        return;
      }
      if (photo == null) return; // Backed out of the picker.
    }
    if (await notifier.achieve(item.id, photo: photo)) {
      router.push(AppRoutes.milestoneDone(item.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final earned = GoalRewards.forMilestones(ref.watch(milestonesProvider))
        .where((line) => line.recordId == item.id)
        .fold(0, (sum, line) => sum + line.pearls);
    final pearls = item.isAchieved
        ? earned
        : item.wantsPhoto
        ? GoalRewards.milestoneWithPhoto
        : GoalRewards.milestone;
    final photo = item.isAchieved ? ref.read(milestoneRepositoryProvider).photo(item.id) : null;
    final proof = (item.isAchieved ? item.provedByPhoto : item.wantsPhoto)
        ? AppStrings.milestonePhoto
        : AppStrings.milestoneSelf;
    final canAchieve = GoalRewards.canAchieve(item, today);

    return GlassCard(
      key: ValueKey('milestone-${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: AppRadius.inputBorder,
                child: Container(
                  width: AppGoals.iconTile,
                  height: AppGoals.iconTile,
                  color: AppTokens.of(context).tint,
                  child: photo == null
                      ? Icon(milestoneIcon(item.category), color: theme.colorScheme.secondary)
                      : Image.memory(
                          photo,
                          fit: BoxFit.cover,
                          semanticLabel: AppStrings.milestonePhotoLabel,
                          errorBuilder: (_, _, _) => const Icon(AppIcons.photoLibrary),
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: theme.textTheme.titleMedium),
                    Text(
                      '${milestoneCategoryName(item.category)} · '
                      '${dateText(item.achievedAt ?? item.due)}',
                      style: muted,
                    ),
                  ],
                ),
              ),
              if (!item.isAchieved)
                RoundIconButton(
                  icon: AppIcons.delete,
                  tooltip: AppStrings.milestoneRemove,
                  onPressed: () async {
                    final notifier = ref.read(milestonesProvider.notifier);
                    final sure = await showConfirmDialog(
                      context,
                      title: AppStrings.milestoneRemoveConfirm,
                      message: item.title,
                      confirmLabel: AppStrings.milestoneRemove,
                    );
                    if (sure) await notifier.remove(item.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: Text(proof, style: theme.textTheme.labelLarge)),
              PearlAmount(pearls),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (item.isAchieved)
            GlassPillButton(
              label: AppStrings.subjectSeeResult,
              onPressed: () => context.push(AppRoutes.milestoneDone(item.id)),
            )
          else
            GlassPillButton(
              label: canAchieve
                  ? AppStrings.milestoneMark
                  : AppStrings.milestoneWait(dateText(GoalRewards.earliestAchieve(item))),
              onPressed: canAchieve ? () => _achieve(context, ref) : null,
            ),
        ],
      ),
    );
  }
}

enum _Confirm { library, camera, plain }

/// How to confirm: with a photo from the phone or the camera, or without one.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.wantsPhoto});

  final bool wantsPhoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void choose(_Confirm choice) => Navigator.of(context).pop(choice);
    const gap = SizedBox(height: AppSpacing.sm + AppSpacing.xs);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.milestoneConfirmTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.milestoneConfirmBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        if (wantsPhoto) ...[
          GradientPillButton(
            label: AppStrings.milestonePickLibrary,
            icon: AppIcons.photoLibrary,
            height: AppButton.compact,
            onPressed: () => choose(_Confirm.library),
          ),
          if (!kIsWeb) ...[
            gap,
            GlassPillButton(
              label: AppStrings.milestonePickCamera,
              icon: AppIcons.camera,
              onPressed: () => choose(_Confirm.camera),
            ),
          ],
          gap,
          GlassPillButton(
            label: AppStrings.milestoneWithoutPhoto,
            onPressed: () => choose(_Confirm.plain),
          ),
        ] else
          GradientPillButton(
            label: AppStrings.milestoneMark,
            height: AppButton.compact,
            onPressed: () => choose(_Confirm.plain),
          ),
        gap,
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.close),
        ),
      ],
    );
  }
}
