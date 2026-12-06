// 6.4 Hồ sơ của tôi (spec 034 US5; Profile board), as part of the reef (lead, 2026-12-06:
// "Rạn san hô của nhóm", phase 3): my mascot, share name and handle on the sea band, numbers only
// the owner sees, then "Cột mốc" as highlight circles (each opens which friends may see it and
// asking a friend to confirm, in a sheet) and "Khoảnh khắc" as a 3:4 grid (each opens who
// reacted and deleting it).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/gret_corner_providers.dart';
import '../../providers/term_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/milestone_confirm.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/friends/profile_parts.dart';
import '../../widgets/goals/goal_widgets.dart' show dateText;
import '../../widgets/ui/ui.dart';

class MyProfileScreen extends ConsumerWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(friendAccountProvider)
        .when(
          skipLoadingOnReload: true,
          loading: () =>
              const ProfilePage(children: [SkeletonBox(height: AppFriends.profileMascot)]),
          error: (error, _) => ProfilePage(
            children: [
              FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).reload),
            ],
          ),
          data: (account) => account == null
              ? const ProfilePage(children: [FriendsNote(AppStrings.postNeedJoin)])
              : _Mine(account),
        );
  }
}

class _Mine extends ConsumerWidget {
  const _Mine(this.account);

  final FriendAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeks = ref.watch(clockProvider)().difference(account.joinedAt).inDays ~/ 7;
    final milestones = [
      for (final item in ref.watch(milestonesProvider))
        if (item.isAchieved) item,
    ];
    return ProfilePage(
      header: ProfileHeader(
        profile: account.profile,
        subtitle:
            '${AppStrings.profileHandle(account.profile.username)} · '
            '${AppStrings.profileWeeks(weeks)}',
      ),
      children: [
        Row(
          children: [
            _Stat('${ref.watch(overallStreakProvider)}', AppStrings.profileStreak),
            const SizedBox(width: AppSpacing.sm),
            _Stat('${ref.watch(pearlBalanceProvider)}', AppStrings.profilePearls, pearl: true),
            const SizedBox(width: AppSpacing.sm),
            _Stat('${milestones.length}', AppStrings.profileMilestones),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const FriendsHint(AppStrings.profileOnlyYou),
        const SizedBox(height: AppSpacing.lg),
        ProfileSection(
          title: AppStrings.profileMilestones,
          child: milestones.isEmpty
              ? const FriendsNote(AppStrings.profileNoMilestones)
              : Highlights(
                  items: [
                    for (final item in milestones)
                      (id: item.id, title: item.title, category: item.category),
                  ],
                  onOpen: (id) =>
                      showAppBottomSheet<void>(context, builder: (_) => _MilestoneSheet(id)),
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const ProfileSection(title: AppStrings.profileMoments, child: _Moments()),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.pearl = false});

  final String value;
  final String label;
  final bool pearl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
        child: MergeSemantics(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (pearl) ...[const PearlIcon(), const SizedBox(width: AppSpacing.xs)],
                  Text(value, style: theme.textTheme.headlineSmall),
                ],
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Moments extends ConsumerWidget {
  const _Moments();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(myPhotosProvider)
        .when(
          loading: () => const SkeletonBox(height: AppFriends.photoHeight),
          error: (error, _) =>
              FriendsProblem(error: error, onRetry: () => ref.invalidate(myPhotosProvider)),
          data: (photos) => photos.isEmpty
              ? const FriendsNote(AppStrings.profileNoMoments)
              : MomentGrid(
                  photos: photos,
                  onOpen: (photo) =>
                      showAppBottomSheet<void>(context, builder: (_) => _Moment(photo)),
                ),
        );
  }
}

/// One of my photos: who reacted, and deleting it.
class _Moment extends ConsumerWidget {
  const _Moment(this.photo);

  final FriendPhoto photo;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await showConfirmDialog(
      context,
      title: AppStrings.momentDelete,
      message: AppStrings.momentDeleteMessage,
      confirmLabel: AppStrings.momentDelete,
    );
    if (!sure || !context.mounted) return;
    final navigator = Navigator.of(context);
    final container = ProviderScope.containerOf(context);
    final done = await runFriendsAction(
      context,
      ref,
      (service, me) => service.deleteMyPhoto(me, photo.id),
    );
    if (!done) return;
    container.invalidate(myPhotosProvider);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final expired = photo.expiredAt(ref.watch(clockProvider)());
    final people = ref.watch(friendsOverviewProvider).value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.cardBorder,
          child: SizedBox(
            height: AppFriends.photoHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FriendImage(photo, description: labelText(photo.label)),
                Positioned(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Align(alignment: Alignment.bottomLeft, child: LabelChip(photo.label)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (photo.caption.isNotEmpty) Text(photo.caption, style: theme.textTheme.bodyLarge),
        FriendsHint(dateText(photo.createdAt)),
        const SizedBox(height: AppSpacing.md),
        if (expired)
          const FriendsNote(AppStrings.momentExpired)
        else ...[
          Text(AppStrings.momentReactions, style: theme.textTheme.titleSmall),
          // Each friend as their mascot with their reaction; never a number (ADR-0019).
          ...ref
              .watch(photoReactionsProvider(photo.id))
              .when(
                loading: () => [const SkeletonBox()],
                error: (_, _) => [const FriendsNote(AppStrings.friendsFailed)],
                data: (reactions) => [
                  if (reactions.isEmpty) const FriendsNote(AppStrings.momentNoReactions),
                  for (final reaction in reactions)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: FriendAvatar(
                        people?.profiles[reaction.viewer],
                        size: AppButton.icon,
                      ),
                      title: Text(personName(people?.profiles[reaction.viewer])),
                      trailing: PersonMenu(
                        uid: reaction.viewer,
                        name: personName(people?.profiles[reaction.viewer]),
                        canRemove: true,
                      ),
                      subtitle: Row(
                        children: [
                          Icon(switch (reaction.kind) {
                            ReactionKind.fire => AppIcons.reactFire,
                            ReactionKind.cheer => AppIcons.reactCheer,
                            ReactionKind.great => AppIcons.reactGreat,
                          }, size: AppFriends.thumbIcon),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(switch (reaction.kind) {
                              ReactionKind.fire => AppStrings.reactionFire,
                              ReactionKind.cheer => AppStrings.reactionCheer,
                              ReactionKind.great => AppStrings.reactionGreat,
                            }),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
        ],
        const SizedBox(height: AppSpacing.md),
        GlassPillButton(
          label: AppStrings.momentDelete,
          icon: AppIcons.delete,
          onPressed: () => _delete(context, ref),
        ),
      ],
    );
  }
}

/// One of my milestones from its highlight: whether friends may see it, and asking a friend to
/// confirm it.
class _MilestoneSheet extends ConsumerWidget {
  const _MilestoneSheet(this.id);

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final milestone = ref.watch(milestonesProvider).where((item) => item.id == id).firstOrNull;
    final me = ref.watch(myUidProvider);
    if (milestone == null || !milestone.isAchieved || me == null) {
      return const FriendsNote(AppStrings.profileNoMilestones);
    }
    final shared = ref.watch(publicMilestonesProvider(me));
    final shown = {for (final item in shared.value ?? const <PublicMilestone>[]) item.id};

    Future<void> show(bool on) async {
      final container = ProviderScope.containerOf(context);
      await runFriendsAction(
        context,
        ref,
        (service, me) =>
            on ? service.showMilestone(me, milestone) : service.hideMilestone(me, milestone.id),
      );
      container.invalidate(publicMilestonesProvider(me));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HighlightHead(
          category: milestone.category,
          title: milestone.title,
          detail: '${categoryText(milestone.category)} · ${dateText(milestone.achievedAt!)}',
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          key: ValueKey('show-${milestone.id}'),
          contentPadding: EdgeInsets.zero,
          title: const Text(AppStrings.profileShow),
          value: shown.contains(milestone.id),
          onChanged: shared.hasValue ? show : null,
        ),
        MilestoneConfirm(milestone),
      ],
    );
  }
}
