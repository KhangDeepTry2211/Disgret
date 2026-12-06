// 4.4 Cột mốc mới (spec 033 user story 3, CreateMilestone board). "Bạn xác nhận" and posting to
// friends are not offered: they need a server.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/goal_rewards.dart';
import '../../data/models/milestone.dart';
import '../../data/repositories/hive_repository.dart' show newId;
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/goals/goal_widgets.dart';
import '../../widgets/ui/ui.dart';
import 'milestones_screen.dart';

class MilestoneFormScreen extends ConsumerStatefulWidget {
  const MilestoneFormScreen({super.key});

  @override
  ConsumerState<MilestoneFormScreen> createState() => _MilestoneFormScreenState();
}

class _MilestoneFormScreenState extends ConsumerState<MilestoneFormScreen> {
  final _title = TextEditingController();
  MilestoneCategory _category = MilestoneCategory.study;
  late final DateTime _today = dateOnly(ref.read(clockProvider)());
  late DateTime _due = DateTime(_today.year, _today.month, _today.day + 30);
  bool _photo = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving) return;
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = AppStrings.milestoneNameRequired);
      return;
    }
    setState(() => _saving = true);
    final router = GoRouter.of(context);
    await ref
        .read(milestonesProvider.notifier)
        .add(
          Milestone(
            id: newId(),
            title: title,
            due: _due,
            createdAt: _today,
            category: _category,
            wantsPhoto: _photo,
          ),
        );
    if (mounted) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.labelLarge;

    return GoalPage(
      title: AppStrings.milestoneNew,
      listKey: const ValueKey('milestone-form-list'),
      children: [
        Text(AppStrings.milestoneWhat, style: label),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 80,
          decoration: InputDecoration(hintText: AppStrings.milestoneWhatHint, errorText: _error),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        Text(AppStrings.milestoneKind, style: label),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final category in MilestoneCategory.values)
              ChoiceChip(
                label: Text(milestoneCategoryName(category)),
                selected: _category == category,
                onSelected: (_) => setState(() => _category = category),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          child: DateRow(
            label: AppStrings.milestoneDue,
            value: _due,
            first: _today,
            last: DateTime(_today.year + 5),
            onChanged: (date) => setState(() => _due = date),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(AppStrings.milestoneProof, style: label),
        const SizedBox(height: AppSpacing.xs),
        PillSegments<bool>(
          options: const [(false, AppStrings.milestoneSelf), (true, AppStrings.milestonePhoto)],
          selected: _photo,
          onSelected: (photo) => setState(() => _photo = photo),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.milestoneProofHint,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          child: RewardRow(
            title: AppStrings.milestoneReward,
            hint: AppStrings.milestoneRewardCap,
            pearls: _photo ? GoalRewards.milestoneWithPhoto : GoalRewards.milestone,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(
          label: AppStrings.milestoneCreate,
          trailingIcon: AppIcons.arrowForward,
          height: AppButton.compact,
          onPressed: _saving ? null : _create,
        ),
      ],
    );
  }
}
