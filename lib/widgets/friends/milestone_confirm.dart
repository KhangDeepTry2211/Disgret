// 6.4 Asking one friend to confirm an achieved milestone (spec 034 US7, ADR-0018 amendment 1).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/milestone.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../ui/ui.dart';
import 'friend_widgets.dart';
import 'person_menu.dart';

/// The confirmation state of [milestone] and the button to ask. Shows nothing until friend
/// sharing is on and loaded.
class MilestoneConfirm extends ConsumerWidget {
  const MilestoneConfirm(this.milestone, {super.key});

  final Milestone milestone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    if (milestone.friendConfirmedAt != null) {
      return Row(
        children: [
          Icon(AppIcons.check, color: theme.colorScheme.secondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(AppStrings.friendConfirmed, style: theme.textTheme.titleSmall)),
        ],
      );
    }
    final overview = ref.watch(friendsOverviewProvider).value;
    if (overview == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final request = overview.asked.where((item) => item.milestoneId == milestone.id).firstOrNull;
    final open = request != null && FriendsRules.isOpen(request, now);
    final name = request == null ? '' : personName(overview.profiles[request.friend]);

    if (request != null && request.status == ConfirmStatus.confirmed) {
      // Saved on the milestone the next time the app reads it.
      return const FriendsNote(AppStrings.friendConfirmed);
    }
    if (open) {
      return Row(
        children: [
          Expanded(child: Text(AppStrings.askConfirmPending(name))),
          TextButton(
            onPressed: () =>
                runFriendsAction(context, ref, (service, _) => service.cancelRequest(request)),
            child: const Text(AppStrings.askCancel),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (request?.status == ConfirmStatus.declined)
          FriendsNote(AppStrings.askConfirmDeclined(name)),
        if (overview.friends.isEmpty)
          const FriendsNote(AppStrings.postNeedFriends)
        else
          GlassPillButton(
            label: AppStrings.askConfirm,
            icon: AppIcons.friends,
            onPressed: () => _ask(context, ref, overview),
          ),
      ],
    );
  }

  Future<void> _ask(BuildContext context, WidgetRef ref, FriendsOverview overview) async {
    final messenger = ScaffoldMessenger.of(context);
    final friend = await showAppBottomSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.askConfirm, style: Theme.of(sheet).textTheme.titleLarge),
          const FriendsHint(AppStrings.askConfirmHint),
          for (final uid in overview.friends)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: FriendAvatar(overview.profiles[uid], size: AppButton.icon),
              title: Text(personName(overview.profiles[uid])),
              onTap: () => Navigator.of(sheet).pop(uid),
            ),
        ],
      ),
    );
    if (friend == null || !context.mounted) return;
    final done = await runFriendsAction(
      context,
      ref,
      (service, me) => service.askToConfirm(me, friend, milestone),
    );
    if (done) messenger.showSnackBar(const SnackBar(content: Text(AppStrings.askConfirmSent)));
  }
}
