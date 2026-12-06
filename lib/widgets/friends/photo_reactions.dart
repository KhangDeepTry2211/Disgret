// 6.4 Reactions on a friend's photo, shared by the feed card and the story viewer (2026-12-06,
// "Rạn san hô của nhóm"): three pills with icon and label, the chosen one filled with a check; a
// double tap leaves "Cổ vũ" with bubbles and never takes it away. Only the poster sees them
// (ADR-0019); nothing here shows a number.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../theme/app_theme.dart';
import '../motion/bubble_burst.dart';
import '../motion/reaction_wiggle.dart';
import '../ui/ui.dart';
import 'friend_widgets.dart';

/// The reaction state of one photo for a screen showing it.
mixin PhotoReacting<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// The photo reacted to.
  FriendPhoto get reactingPhoto;

  /// This student's reaction when the screen was built (the feed's `mine`).
  ReactionKind? get initialReaction;

  late ReactionKind? reaction = initialReaction;
  bool _busy = false;

  /// Bumped each time a reaction is chosen, so its pill wiggles.
  final Map<ReactionKind, int> _wiggles = {};

  /// Takes a newer reaction from the feed unless a choice is being saved.
  void syncReaction(ReactionKind? before, ReactionKind? now) {
    if (!_busy && before != now) reaction = now;
  }

  /// Shows the choice at once and takes it back if it could not be saved.
  Future<void> react(ReactionKind kind) async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    final before = reaction;
    final next = before == kind ? null : kind;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      reaction = next;
      if (next != null) _wiggles[next] = (_wiggles[next] ?? 0) + 1;
    });
    try {
      await service.react(me, reactingPhoto.id, next);
    } on Exception {
      if (mounted) setState(() => reaction = before);
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.friendsFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A double tap leaves "Cổ vũ" with bubbles where the finger was ([at], global); it never
  /// takes it away.
  void cheerAt(Offset? at) {
    if (at != null) {
      BubbleBurst.showAt(
        context,
        Rect.fromCenter(center: at, width: AppFriends.burst, height: AppFriends.burst),
      );
    }
    if (reaction != ReactionKind.cheer) react(ReactionKind.cheer);
  }

  /// The three pills; [onPhoto] draws them for a picture behind them.
  Widget reactionPills({required bool onPhoto}) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      for (final (kind, icon, label) in const [
        (ReactionKind.fire, AppIcons.reactFire, AppStrings.reactionFire),
        (ReactionKind.cheer, AppIcons.reactCheer, AppStrings.reactionCheer),
        (ReactionKind.great, AppIcons.reactGreat, AppStrings.reactionGreat),
      ])
        ReactionWiggle(
          trigger: _wiggles[kind] ?? 0,
          child: ReactionPill(
            icon: icon,
            label: label,
            selected: reaction == kind,
            onPhoto: onPhoto,
            sparks: kind == ReactionKind.fire ? AppFriends.spark : null,
            onTap: () => react(kind),
          ),
        ),
    ],
  );
}

/// A reaction as a pill; the chosen one is filled and shows a check, not colour alone. On a
/// photo the others are dark glass, readable on any picture.
class ReactionPill extends StatelessWidget {
  const ReactionPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPhoto,
    required this.onTap,
    this.sparks,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool onPhoto;
  final VoidCallback onTap;

  /// Bubbles in this colour fly up when the reaction is chosen ("Cháy quá").
  final Color? sparks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected || onPhoto ? AppColors.onNavy : theme.colorScheme.onSurface;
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
      child: Builder(
        builder: (context) => Pressable(
          onTap: () {
            if (!selected && sparks != null) BubbleBurst.showFrom(context, colour: sparks);
            onTap();
          },
          child: selected
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppTokens.of(context).buttonGradient,
                    borderRadius: AppRadius.pillBorder,
                  ),
                  child: content,
                )
              : onPhoto
              ? DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppFriends.photoChip,
                    borderRadius: AppRadius.pillBorder,
                  ),
                  child: content,
                )
              : GlassSurface(borderRadius: AppRadius.pillBorder, child: content),
        ),
      ),
    );
  }
}

/// The words at the bottom of a photo: the label sticker, the caption and the pills over the navy
/// scrim. The scrim and the words let touches through to the picture, so a double tap anywhere
/// but on a pill cheers.
class PhotoWords extends StatelessWidget {
  const PhotoWords({
    required this.label,
    this.caption,
    this.pills,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.xl,
      AppSpacing.md,
      AppSpacing.md,
    ),
    super.key,
  });

  final PhotoLabel label;
  final Widget? caption;
  final Widget? pills;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: AppFriends.scrim,
                  stops: AppFriends.scrimStops,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabelChip(label),
                    if (caption case final words?) ...[
                      const SizedBox(height: AppSpacing.sm),
                      words,
                    ],
                  ],
                ),
              ),
              if (pills case final row?) ...[const SizedBox(height: AppSpacing.sm), row],
            ],
          ),
        ),
      ],
    );
  }
}

/// Who posted a photo, laid over it: their mascot, name and how long ago; a button to their
/// profile.
class PosterPill extends StatelessWidget {
  const PosterPill({
    required this.profile,
    required this.name,
    required this.age,
    required this.onTap,
    super.key,
  });

  final ShareProfile? profile;
  final String name;
  final Duration age;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: AppStrings.friendsOpenProfile(name),
      excludeSemantics: true,
      child: Pressable(
        key: const ValueKey('photo-poster'),
        onTap: onTap,
        child: PhotoChip(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FriendAvatar(profile, size: AppFriends.avatarSmall),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: AppSpacing.sm),
              Text(
                AppStrings.friendsAgo(age),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.onNavySecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
