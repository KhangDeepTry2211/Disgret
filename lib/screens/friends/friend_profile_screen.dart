// 6.4 Hồ sơ bạn bè (spec 034 US5; Profile board): share name, username, Gret and the milestones
// the friend chose to show. No streak, pearls or counts.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/goals/goal_widgets.dart' show dateText;
import '../../widgets/ui/ui.dart';
import 'my_profile_screen.dart';

class FriendProfileScreen extends ConsumerWidget {
  const FriendProfileScreen({required this.uid, super.key});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final overview = ref.watch(friendsOverviewProvider);
    final people = overview.value;
    final friend = people != null && people.friends.contains(uid) ? people.profiles[uid] : null;

    if (friend == null) {
      return ProfilePage(
        children: [
          overview.when(
            loading: () => const SkeletonBox(height: AppFriends.profileAvatar),
            error: (error, _) =>
                FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).reload),
            // Not a friend any more, blocked or reported.
            data: (_) => const FriendsNote(AppStrings.profileGone),
          ),
        ],
      );
    }

    return ProfilePage(
      actions: [PersonMenu(uid: uid, name: friend.shareName, canRemove: true)],
      children: [
        ProfileHeader(profile: friend, subtitle: AppStrings.profileHandle(friend.username)),
        const SizedBox(height: AppSpacing.lg),
        Text(AppStrings.profileMilestones, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...ref
            .watch(publicMilestonesProvider(uid))
            .when(
              loading: () => [const SkeletonBox(height: AppFriends.profileAvatar)],
              error: (error, _) => [
                FriendsProblem(
                  error: error,
                  onRetry: () => ref.invalidate(publicMilestonesProvider(uid)),
                ),
              ],
              data: (milestones) => [
                if (milestones.isEmpty) const FriendsNote(AppStrings.profileNoShared),
                for (final milestone in milestones)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(milestone.title, style: theme.textTheme.titleSmall),
                          FriendsHint(
                            '${categoryText(milestone.category)} · '
                            '${dateText(milestone.achievedAt)}'
                            '${milestone.friendConfirmed ? ' · ${AppStrings.friendConfirmed}' : ''}',
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
      ],
    );
  }
}
