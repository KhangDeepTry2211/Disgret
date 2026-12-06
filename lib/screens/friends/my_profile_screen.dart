// 6.4 Hồ sơ của tôi (spec 034 US5; Profile board): the share name and Gret, numbers only the owner
// sees, "Khoảnh khắc" (my photos, deletable at any time) and "Cột mốc" (which friends may see, and
// asking a friend to confirm).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../data/models/milestone.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/gret_corner_providers.dart';
import '../../providers/term_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/milestone_confirm.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/goals/goal_widgets.dart' show dateText;
import '../../widgets/ui/ui.dart';

enum _Part { moments, milestones }

class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  _Part _part = _Part.moments;

  @override
  Widget build(BuildContext context) {
    return ProfilePage(
      children: ref
          .watch(friendAccountProvider)
          .when(
            skipLoadingOnReload: true,
            loading: () => [const SkeletonBox(height: AppFriends.profileAvatar)],
            error: (error, _) => [
              FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).reload),
            ],
            data: (account) => account == null
                ? [const FriendsNote(AppStrings.postNeedJoin)]
                : _content(context, account),
          ),
    );
  }

  List<Widget> _content(BuildContext context, FriendAccount account) {
    final weeks = ref.watch(clockProvider)().difference(account.joinedAt).inDays ~/ 7;
    final milestones = [
      for (final item in ref.watch(milestonesProvider))
        if (item.isAchieved) item,
    ];
    return [
      ProfileHeader(
        profile: account.profile,
        subtitle:
            '${AppStrings.profileHandle(account.profile.username)} · '
            '${AppStrings.profileWeeks(weeks)}',
      ),
      const SizedBox(height: AppSpacing.md),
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
      const SizedBox(height: AppSpacing.md),
      PillSegments<_Part>(
        options: const [
          (_Part.moments, AppStrings.profileMoments),
          (_Part.milestones, AppStrings.profileMilestones),
        ],
        selected: _part,
        onSelected: (part) => setState(() => _part = part),
      ),
      const SizedBox(height: AppSpacing.md),
      if (_part == _Part.moments) const _Moments() else _Milestones(milestones),
    ];
  }
}

/// The page of both profiles: a back button, the title and the tab bar's space below.
class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.children, this.actions = const [], super.key});

  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: GlassScope(
            blur: false,
            child: ListView(
              key: const ValueKey('friends-profile'),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Row(
                  children: [
                    GlassBackButton(onPressed: () => context.go(AppRoutes.friends)),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        AppStrings.profileTitle,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    ...actions,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({required this.profile, required this.subtitle, super.key});

  final ShareProfile profile;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        FriendAvatar(profile, size: AppFriends.profileAvatar),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.shareName, style: theme.textTheme.titleLarge),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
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
              : GridView.count(
                  crossAxisCount: AppFriends.gridColumns,
                  mainAxisSpacing: AppFriends.gridGap,
                  crossAxisSpacing: AppFriends.gridGap,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (final photo in photos)
                      Semantics(
                        container: true,
                        button: true,
                        label: labelText(photo.label),
                        child: Pressable(
                          key: ValueKey('moment-${photo.id}'),
                          onTap: () =>
                              showAppBottomSheet<void>(context, builder: (_) => _Moment(photo)),
                          child: ClipRRect(
                            borderRadius: AppRadius.inputBorder,
                            child: FriendImage(photo, description: labelText(photo.label)),
                          ),
                        ),
                      ),
                  ],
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
            child: FriendImage(photo, description: labelText(photo.label)),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(labelText(photo.label), style: theme.textTheme.titleMedium),
        if (photo.caption.isNotEmpty) Text(photo.caption, style: theme.textTheme.bodyLarge),
        FriendsHint(dateText(photo.createdAt)),
        const SizedBox(height: AppSpacing.md),
        if (expired)
          const FriendsNote(AppStrings.momentExpired)
        else ...[
          Text(AppStrings.momentReactions, style: theme.textTheme.titleSmall),
          // Names and their reaction; never a number (ADR-0019).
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
                      subtitle: Text(switch (reaction.kind) {
                        ReactionKind.fire => AppStrings.reactionFire,
                        ReactionKind.cheer => AppStrings.reactionCheer,
                        ReactionKind.great => AppStrings.reactionGreat,
                      }),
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

class _Milestones extends ConsumerWidget {
  const _Milestones(this.milestones);

  /// The achieved ones.
  final List<Milestone> milestones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final me = ref.watch(myUidProvider);
    if (milestones.isEmpty || me == null) {
      return const FriendsNote(AppStrings.profileNoMilestones);
    }
    final shared = ref.watch(publicMilestonesProvider(me));
    final shown = {for (final item in shared.value ?? const <PublicMilestone>[]) item.id};

    Future<void> show(Milestone milestone, bool on) async {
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
      children: [
        for (final milestone in milestones)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(milestone.title, style: theme.textTheme.titleSmall),
                  FriendsHint(
                    '${categoryText(milestone.category)} · ${dateText(milestone.achievedAt!)}',
                  ),
                  SwitchListTile(
                    key: ValueKey('show-${milestone.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(AppStrings.profileShow),
                    value: shown.contains(milestone.id),
                    onChanged: shared.hasValue ? (on) => show(milestone, on) : null,
                  ),
                  MilestoneConfirm(milestone),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
