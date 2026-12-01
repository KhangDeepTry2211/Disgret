// 6.4 Tab "Bạn bè" (spec 034 US1, US4; Feed board): the consent screen until the student joins,
// then the avatar row, at most 20 photos of the last 24 hours and a closing card. No numbers on
// photos or people, and nothing loads after the card (ADR-0019).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../router/app_router.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/mascot/gret_view.dart';
import '../../widgets/ui/ui.dart';
import 'friends_consent_view.dart';

class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: GlassScope(
            blur: false,
            child: ref
                .watch(friendAccountProvider)
                .when(
                  skipLoadingOnReload: true,
                  loading: () => const SkeletonCards(padding: EdgeInsets.all(AppSpacing.md)),
                  error: (error, _) => Center(
                    child: FriendsProblem(
                      error: error,
                      onRetry: ref.read(friendsActionsProvider).reload,
                    ),
                  ),
                  data: (account) =>
                      account == null ? const FriendsConsentView() : _Feed(account: account),
                ),
          ),
        ),
      ),
    );
  }
}

class _Feed extends ConsumerWidget {
  const _Feed({required this.account});

  final FriendAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final overview = ref.watch(friendsOverviewProvider);
    final feed = ref.watch(friendsFeedProvider);
    final people = overview.value;
    final waiting = people != null && (people.incoming.isNotEmpty || people.toAnswer.isNotEmpty);

    return RefreshIndicator(
      onRefresh: () async {
        ref.read(friendsActionsProvider).refresh();
        await ref.read(friendsFeedProvider.future).then((_) {}, onError: (_) {});
      },
      child: ListView(
        key: const ValueKey('friends-feed'),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Row(
            children: [
              Expanded(child: Text(AppStrings.friendsTitle, style: theme.textTheme.headlineMedium)),
              RoundIconButton(
                icon: AppIcons.addFriend,
                tooltip: AppStrings.friendsAdd,
                onPressed: () => context.push(AppRoutes.friendsManage),
              ),
              const SizedBox(width: AppSpacing.sm),
              RoundIconButton(
                icon: AppIcons.camera,
                tooltip: AppStrings.friendsCamera,
                variant: RoundIconVariant.primary,
                onPressed: () => context.push(AppRoutes.friendsPost),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _AvatarRow(account: account, overview: people),
          if (waiting) ...[
            const SizedBox(height: AppSpacing.sm),
            GlassCard(
              child: Row(
                children: [
                  Expanded(child: Text(AppStrings.feedWaiting, style: theme.textTheme.titleSmall)),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.friendsManage),
                    child: const Text(AppStrings.feedWaitingOpen),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ...feed.when(
            skipLoadingOnReload: true,
            loading: () => [
              const Skeleton(
                child: SkeletonBox(height: AppFriends.photoHeight, radius: AppRadius.card),
              ),
            ],
            error: (error, _) => [
              FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).refresh),
            ],
            data: (data) => _photos(context, ref, data, people),
          ),
        ],
      ),
    );
  }

  List<Widget> _photos(
    BuildContext context,
    WidgetRef ref,
    FeedData data,
    FriendsOverview? people,
  ) {
    if (people != null && people.friends.isEmpty) {
      return [
        _EndCard(
          title: AppStrings.feedNoFriends,
          hint: AppStrings.feedNoFriendsHint,
          action: GradientPillButton(
            label: AppStrings.friendsAdd,
            height: AppButton.compact,
            onPressed: () => context.push(AppRoutes.friendsManage),
          ),
        ),
      ];
    }
    if (data.allRefused) {
      return const [_EndCard(title: AppStrings.feedRefused, hint: AppStrings.feedRefusedHint)];
    }
    final now = ref.watch(clockProvider)();
    // A photo may expire while the screen is open.
    final photos = [
      for (final photo in data.page.photos)
        if (!photo.expiredAt(now)) photo,
    ];
    return [
      for (final photo in photos)
        _PhotoCard(
          key: ValueKey('photo-${photo.id}'),
          photo: photo,
          profile: people?.profiles[photo.owner],
          age: now.difference(photo.createdAt),
          reaction: data.mine[photo.id],
        ),
      _EndCard(
        title: AppStrings.feedEnd(photos.length, more: data.page.more),
        hint: AppStrings.feedEndHint,
      ),
    ];
  }
}

class _AvatarRow extends StatelessWidget {
  const _AvatarRow({required this.account, required this.overview});

  final FriendAccount account;
  final FriendsOverview? overview;

  @override
  Widget build(BuildContext context) {
    Widget person(ShareProfile? profile, String name, String route) => Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Semantics(
        container: true,
        button: true,
        label: AppStrings.friendsOpenProfile(name),
        excludeSemantics: true,
        child: Pressable(
          onTap: () => context.go(route),
          child: SizedBox(
            width: AppFriends.avatar + AppSpacing.xs,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FriendAvatar(profile),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      height: AppFriends.rowHeight,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          person(account.profile, AppStrings.friendsMe, AppRoutes.friendsMe),
          for (final uid in overview?.friends ?? const <String>[])
            person(
              overview!.profiles[uid],
              personName(overview!.profiles[uid]),
              AppRoutes.friendProfile(uid),
            ),
        ],
      ),
    );
  }
}

class _PhotoCard extends ConsumerStatefulWidget {
  const _PhotoCard({
    required this.photo,
    required this.profile,
    required this.age,
    required this.reaction,
    super.key,
  });

  final FriendPhoto photo;
  final ShareProfile? profile;
  final Duration age;
  final ReactionKind? reaction;

  @override
  ConsumerState<_PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends ConsumerState<_PhotoCard> {
  late ReactionKind? _reaction = widget.reaction;
  bool _busy = false;

  @override
  void didUpdateWidget(_PhotoCard old) {
    super.didUpdateWidget(old);
    if (!_busy && old.reaction != widget.reaction) _reaction = widget.reaction;
  }

  /// Shows the choice at once and takes it back if it could not be saved.
  Future<void> _react(ReactionKind kind) async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    final before = _reaction;
    final next = before == kind ? null : kind;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _reaction = next;
    });
    try {
      await service.react(me, widget.photo.id, next);
    } on Exception {
      if (mounted) setState(() => _reaction = before);
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.friendsFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    final name = personName(widget.profile);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppFriends.photoRadius),
            child: AspectRatio(
              aspectRatio: AppFriends.photoAspect,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FriendImage(photo, description: AppStrings.photoOf(name)),
                  Positioned(
                    left: AppSpacing.sm,
                    right: AppButton.icon + AppSpacing.md,
                    top: AppSpacing.sm,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: PhotoChip(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FriendAvatar(widget.profile, size: AppFriends.avatarSmall),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              AppStrings.friendsAgo(widget.age),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.onNavySecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.sm,
                    top: AppSpacing.sm,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: AppFriends.photoChip,
                        shape: BoxShape.circle,
                      ),
                      child: IconTheme.merge(
                        data: const IconThemeData(color: AppColors.onNavy),
                        child: PersonMenu(
                          uid: photo.owner,
                          name: name,
                          photoId: photo.id,
                          canRemove: true,
                        ),
                      ),
                    ),
                  ),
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
          if (photo.caption.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(photo.caption, style: Theme.of(context).textTheme.bodyLarge),
          ],
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (kind, icon, label) in const [
                (ReactionKind.fire, AppIcons.reactFire, AppStrings.reactionFire),
                (ReactionKind.cheer, AppIcons.reactCheer, AppStrings.reactionCheer),
                (ReactionKind.great, AppIcons.reactGreat, AppStrings.reactionGreat),
              ])
                _ReactionChip(
                  icon: icon,
                  label: label,
                  selected: _reaction == kind,
                  onTap: () => _react(kind),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FriendsHint(AppStrings.reactionPrivate(name)),
        ],
      ),
    );
  }
}

/// A reaction as a pill; the chosen one is filled and shows a check, not colour alone.
class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? AppColors.onNavy : theme.colorScheme.onSurface;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: SizedBox(
        height: AppButton.icon,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? AppIcons.done : icon, size: AppButton.iconGlyph, color: color),
            const SizedBox(width: AppSpacing.sm),
            Text(label, style: theme.textTheme.titleSmall?.copyWith(color: color)),
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: selected
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppTokens.of(context).buttonGradient,
                  borderRadius: AppRadius.pillBorder,
                ),
                child: content,
              )
            : GlassSurface(borderRadius: AppRadius.pillBorder, child: content),
      ),
    );
  }
}

/// Where the feed stops (spec 034 FR-008).
class _EndCard extends StatelessWidget {
  const _EndCard({required this.title, required this.hint, this.action});

  final String title;
  final String hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      key: const ValueKey('friends-end'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const ExcludeSemantics(
                child: GretView(state: GretState.happy, width: AppFriends.endGret, bob: false),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    FriendsHint(hint),
                  ],
                ),
              ),
            ],
          ),
          if (action != null) ...[const SizedBox(height: AppSpacing.md), action!],
        ],
      ),
    );
  }
}
