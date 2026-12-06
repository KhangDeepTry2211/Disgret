// 6.4 Hồ sơ bạn bè (spec 034 US5; Profile board), as part of the reef (lead, 2026-12-06:
// "Rạn san hô của nhóm", phase 3): their mascot, share name and handle on the sea band, the
// milestones they chose to show as highlight circles (read only), and their photos to me still in
// the feed as a 3:4 grid that opens the story viewer. No streak, pearls or counts.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/friends/profile_parts.dart';
import '../../widgets/goals/goal_widgets.dart' show dateText;
import '../../widgets/ui/ui.dart';

class FriendProfileScreen extends ConsumerWidget {
  const FriendProfileScreen({required this.uid, super.key});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(friendsOverviewProvider);
    final people = overview.value;
    final friend = people != null && people.friends.contains(uid) ? people.profiles[uid] : null;

    if (friend == null) {
      return ProfilePage(
        children: [
          overview.when(
            loading: () => const SkeletonBox(height: AppFriends.profileMascot),
            error: (error, _) =>
                FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).reload),
            // Not a friend any more, blocked or reported.
            data: (_) => const FriendsNote(AppStrings.profileGone),
          ),
        ],
      );
    }

    final name = friend.shareName;
    final now = ref.watch(clockProvider)();
    final feed = ref.watch(friendsFeedProvider);
    final viewed = ref.watch(viewedPhotosProvider);
    final photos = [
      for (final photo in feed.value?.page.photos ?? const <FriendPhoto>[])
        if (photo.owner == uid && !photo.expiredAt(now)) photo,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final news = photos.any((photo) => !viewed.contains(photo.id));

    return ProfilePage(
      actions: [PersonMenu(uid: uid, name: name, canRemove: true)],
      header: ProfileHeader(
        profile: friend,
        subtitle: AppStrings.profileHandle(friend.username),
        // Like on the feed's band: asleep when they sent you nothing in 24 hours.
        mood: photos.isEmpty ? MascotMood.sleeping : MascotMood.happy,
        ring: photos.isEmpty
            ? AppColors.transparent
            : news
            ? AppFriends.newRing
            : AppFriends.plainRing,
        openLabel: AppStrings.reefMoments(name, news: news),
        onOpen: photos.isEmpty ? null : () => context.push(AppRoutes.friendMoments(uid)),
      ),
      children: [
        ProfileSection(
          title: AppStrings.profileMilestones,
          child: ref
              .watch(publicMilestonesProvider(uid))
              .when(
                loading: () => const SkeletonBox(height: AppFriends.highlight),
                error: (error, _) => FriendsProblem(
                  error: error,
                  onRetry: () => ref.invalidate(publicMilestonesProvider(uid)),
                ),
                data: (milestones) => milestones.isEmpty
                    ? const FriendsNote(AppStrings.profileNoShared)
                    : Highlights(
                        items: [
                          for (final item in milestones)
                            (id: item.id, title: item.title, category: item.category),
                        ],
                        onOpen: (id) => showAppBottomSheet<void>(
                          context,
                          builder: (_) =>
                              _SharedMilestone(milestones.firstWhere((item) => item.id == id)),
                        ),
                      ),
              ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ProfileSection(
          title: AppStrings.profileMoments,
          child: feed.value == null
              ? feed.hasError
                    ? FriendsProblem(
                        error: feed.error!,
                        onRetry: ref.read(friendsActionsProvider).reload,
                      )
                    : const SkeletonBox(height: AppFriends.photoHeight)
              : photos.isEmpty
              ? FriendsNote(AppStrings.profileFriendNoMoments(name))
              : MomentGrid(
                  photos: photos,
                  keyPrefix: 'profile-photo',
                  onOpen: (photo) => context.push(AppRoutes.friendMoments(uid, photo: photo.id)),
                ),
        ),
      ],
    );
  }
}

/// A friend's milestone from its highlight, read only.
class _SharedMilestone extends StatelessWidget {
  const _SharedMilestone(this.milestone);

  final PublicMilestone milestone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HighlightHead(
          category: milestone.category,
          title: milestone.title,
          detail: '${categoryText(milestone.category)} · ${dateText(milestone.achievedAt)}',
        ),
        if (milestone.friendConfirmed) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(AppIcons.check, color: theme.colorScheme.secondary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(AppStrings.friendConfirmed, style: theme.textTheme.titleSmall)),
            ],
          ),
        ],
      ],
    );
  }
}
