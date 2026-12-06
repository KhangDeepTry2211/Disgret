// 6.4 A friend's photos as stories (lead, 2026-12-06: "Rạn san hô của nhóm", phase 2;
// docs/superpowers/specs/2026-12-06-friends-reef-design.md). Opened from an awake mascot on the
// sea band, over the tab bar. Their photos from the feed already loaded, oldest first, starting at
// the first one not shown yet; each photo shown is kept as seen on the phone (never sent). No
// auto-advance: the left third goes back, anywhere else forward; after the last photo it moves on
// to the next friend with new photos in the band's order, then closes. A downward fling, the close
// button or back closes it. A double tap cheers. A tile on the friend's profile opens it at that
// photo (phase 3).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/friends/photo_reactions.dart';
import '../../widgets/friends/reef_band.dart';
import '../../widgets/ui/ui.dart';

class FriendMomentsScreen extends ConsumerStatefulWidget {
  const FriendMomentsScreen({required this.uid, this.photoId, super.key});

  /// Whose photos open first.
  final String uid;

  /// The photo to start at (a tile on their profile); otherwise the first one not seen yet.
  final String? photoId;

  @override
  ConsumerState<FriendMomentsScreen> createState() => _FriendMomentsScreenState();
}

class _FriendMomentsScreenState extends ConsumerState<FriendMomentsScreen> {
  late String _owner = widget.uid;

  /// The photo on screen; null until the first build picks where to start.
  late String? _photoId = widget.photoId;
  bool _closing = false;

  void _close() {
    if (_closing) return;
    _closing = true;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.friends);
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(friendsFeedProvider).value;
    final people = ref.watch(friendsOverviewProvider).value;
    final viewed = ref.watch(viewedPhotosProvider);
    final now = ref.watch(clockProvider)();
    final all = [
      for (final photo in feed?.page.photos ?? const <FriendPhoto>[])
        if (!photo.expiredAt(now)) photo,
    ];
    final photos = [
      for (final photo in all)
        if (photo.owner == _owner) photo,
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    Widget backdrop(Widget? child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(backgroundColor: AppFriends.storyBackdrop, body: child),
    );

    if (photos.isEmpty) {
      // Nothing (left) to show: the feed is still loading, or the photos expired or were hidden.
      if (feed != null) WidgetsBinding.instance.addPostFrameCallback((_) => _close());
      return backdrop(null);
    }
    var index = photos.indexWhere((photo) => photo.id == _photoId);
    if (index < 0) {
      index = photos.indexWhere((photo) => !viewed.contains(photo.id));
      if (index < 0) index = 0;
    }
    final photo = photos[index];
    _photoId = photo.id;
    if (!viewed.contains(photo.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(viewedPhotosProvider.notifier).markViewed(photo);
      });
    }

    void previous() {
      if (index > 0) setState(() => _photoId = photos[index - 1].id);
    }

    void next() {
      if (index + 1 < photos.length) {
        setState(() => _photoId = photos[index + 1].id);
        return;
      }
      final others = [
        for (final uid in ReefBand.withNews(people?.friends ?? const [], all, {
          ...viewed,
          photo.id,
        }))
          if (uid != _owner) uid,
      ];
      if (others.isEmpty) {
        _close();
      } else {
        setState(() {
          _owner = others.first;
          _photoId = null;
        });
      }
    }

    return backdrop(
      GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > AppFriends.storyCloseSpeed) _close();
        },
        child: AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.storyFade),
          child: _Moment(
            key: ValueKey('moment-${photo.id}'),
            photo: photo,
            profile: people?.profiles[photo.owner],
            reaction: feed?.mine[photo.id],
            age: now.difference(photo.createdAt),
            index: index,
            count: photos.length,
            onPrevious: previous,
            onNext: next,
            onClose: _close,
          ),
        ),
      ),
    );
  }
}

/// One photo full screen: the bars, who posted it, the menu and close at the top, the words and
/// reactions at the bottom, and the two tap zones.
class _Moment extends ConsumerStatefulWidget {
  const _Moment({
    required this.photo,
    required this.profile,
    required this.reaction,
    required this.age,
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
    super.key,
  });

  final FriendPhoto photo;
  final ShareProfile? profile;
  final ReactionKind? reaction;
  final Duration age;
  final int index;
  final int count;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;

  @override
  ConsumerState<_Moment> createState() => _MomentState();
}

class _MomentState extends ConsumerState<_Moment> with PhotoReacting<_Moment> {
  Offset? _tapAt;

  @override
  FriendPhoto get reactingPhoto => widget.photo;

  @override
  ReactionKind? get initialReaction => widget.reaction;

  @override
  void didUpdateWidget(_Moment old) {
    super.didUpdateWidget(old);
    syncReaction(old.reaction, widget.reaction);
  }

  Widget _zone(String label, VoidCallback onTap) => Semantics(
    container: true,
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onDoubleTapDown: (details) => _tapAt = details.globalPosition,
      onDoubleTap: () => cheerAt(_tapAt),
      child: const SizedBox.expand(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = widget.photo;
    final name = personName(widget.profile);
    final insets = MediaQuery.paddingOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        FriendImage(photo, description: AppStrings.photoOf(name)),
        LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              SizedBox(
                width: constraints.maxWidth * AppFriends.storyPrevious,
                child: _zone(AppStrings.momentsPrevious, widget.onPrevious),
              ),
              Expanded(child: _zone(AppStrings.momentsNext, widget.onNext)),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: AppFriends.scrim,
                stops: AppFriends.scrimStops,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.sm,
                insets.top + AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.lg,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < widget.count; i++)
                        Expanded(
                          child: Container(
                            key: ValueKey('story-bar-$i-${i <= widget.index ? 'done' : 'todo'}'),
                            height: AppFriends.storyBar,
                            margin: const EdgeInsets.symmetric(
                              horizontal: AppFriends.storyBarGap / 2,
                            ),
                            decoration: BoxDecoration(
                              color: i <= widget.index
                                  ? AppFriends.storyBarDone
                                  : AppFriends.storyBarTodo,
                              borderRadius: AppRadius.pillBorder,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: PosterPill(
                            profile: widget.profile,
                            name: name,
                            age: widget.age,
                            onTap: () => context.go(AppRoutes.friendProfile(photo.owner)),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      DecoratedBox(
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
                      const SizedBox(width: AppSpacing.sm),
                      RoundIconButton(
                        icon: AppIcons.close,
                        tooltip: AppStrings.close,
                        variant: RoundIconVariant.onDark,
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: PhotoWords(
            label: photo.label,
            caption: photo.caption.isEmpty
                ? null
                : Text(
                    photo.caption,
                    maxLines: AppFriends.captionLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.onNavy),
                  ),
            pills: reactionPills(onPhoto: true),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.md + insets.bottom,
            ),
          ),
        ),
      ],
    );
  }
}
