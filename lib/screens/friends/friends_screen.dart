// 6.4 Tab "Bạn bè" (spec 034 US1, US4; Feed board): the consent screen until the student joins,
// then the sea band of mascots, at most 20 photos of the last 24 hours and a closing card. No
// numbers on photos or people, and nothing loads after the card (ADR-0019).
// "Rạn san hô của nhóm" (lead, 2026-12-06; docs/superpowers/specs/2026-12-06-friends-reef-design.md):
// full-bleed 4:5 photos with the label, caption and reactions on them, double tap to cheer.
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
import '../../widgets/friends/photo_reactions.dart';
import '../../widgets/friends/reef_band.dart';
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
    final now = ref.watch(clockProvider)();
    // A photo may expire while the screen is open.
    final shown = [
      for (final photo in feed.value?.page.photos ?? const <FriendPhoto>[])
        if (!photo.expiredAt(now)) photo,
    ];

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
          ReefBand(
            account: account,
            overview: people,
            photos: shown,
            viewed: ref.watch(viewedPhotosProvider),
          ),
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
                child: SkeletonBox(height: AppFriends.feedSkeleton, radius: AppRadius.card),
              ),
            ],
            error: (error, _) => [
              FriendsProblem(error: error, onRetry: ref.read(friendsActionsProvider).refresh),
            ],
            data: (data) => _photos(context, ref, data, people, shown, now),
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
    List<FriendPhoto> photos,
    DateTime now,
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
        // Back to studying, never a second way into a session (ADR-0002).
        action: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.go(AppRoutes.today),
            child: const Text(AppStrings.feedBackToStudy),
          ),
        ),
      ),
    ];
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

class _PhotoCardState extends ConsumerState<_PhotoCard> with PhotoReacting<_PhotoCard> {
  /// Where the last double tap landed, for its bubbles.
  Offset? _tapAt;

  @override
  FriendPhoto get reactingPhoto => widget.photo;

  @override
  ReactionKind? get initialReaction => widget.reaction;

  @override
  void didUpdateWidget(_PhotoCard old) {
    super.didUpdateWidget(old);
    syncReaction(old.reaction, widget.reaction);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = widget.photo;
    final name = personName(widget.profile);
    // Large text would cover most of the picture: the words and the pills go under it.
    final onPhoto = MediaQuery.textScalerOf(context).scale(1) <= AppFriends.overlayMaxTextScale;
    final caption = photo.caption.isEmpty
        ? null
        : Text(
            photo.caption,
            maxLines: onPhoto ? AppFriends.captionLines : null,
            overflow: onPhoto ? TextOverflow.ellipsis : null,
            style: theme.textTheme.bodyLarge?.copyWith(color: onPhoto ? AppColors.onNavy : null),
          );
    final pills = reactionPills(onPhoto: onPhoto);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppFriends.photoRadius),
            child: AspectRatio(
              key: ValueKey('photo-frame-${photo.id}'),
              aspectRatio: AppFriends.photoAspect,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    // The picture may still be decoding: the whole frame takes the double tap.
                    behavior: HitTestBehavior.opaque,
                    onDoubleTapDown: (details) => _tapAt = details.globalPosition,
                    onDoubleTap: () => cheerAt(_tapAt),
                    child: FriendImage(photo, description: AppStrings.photoOf(name)),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: PhotoWords(
                      label: photo.label,
                      caption: onPhoto ? caption : null,
                      pills: onPhoto ? pills : null,
                    ),
                  ),
                  Positioned(
                    left: AppSpacing.sm,
                    right: AppButton.icon + AppSpacing.md,
                    top: AppSpacing.sm,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: PosterPill(
                        profile: widget.profile,
                        name: name,
                        age: widget.age,
                        onTap: () => context.go(AppRoutes.friendProfile(photo.owner)),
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
                ],
              ),
            ),
          ),
          if (!onPhoto) ...[
            if (caption != null) ...[const SizedBox(height: AppSpacing.sm), caption],
            const SizedBox(height: AppSpacing.sm),
            pills,
          ],
          const SizedBox(height: AppSpacing.sm),
          FriendsHint(AppStrings.reactionPrivate(name)),
        ],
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
