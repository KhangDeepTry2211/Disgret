// 6.4 The pieces both profiles share (lead, 2026-12-06: "Rạn san hô của nhóm", phase 3;
// docs/superpowers/specs/2026-12-06-friends-reef-design.md): the page with the sea band at the top,
// the person's big mascot, name and handle on it, milestones as highlight circles and photos as a
// 3:4 grid with the minutes on a small pill. Never a number about people.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../data/models/friends.dart';
import '../../data/models/milestone.dart';
import '../../l10n/app_strings.dart';
import '../../router/app_router.dart';
import '../../screens/milestones/milestones_screen.dart' show milestoneIcon;
import '../../theme/app_theme.dart';
import '../ui/ui.dart';
import 'friend_widgets.dart';
import 'person_menu.dart';

/// The page of both profiles: the sea band with back, the title, [actions] and the person
/// ([header]), then [children], with the tab bar's space below.
class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.children, this.header, this.actions = const [], super.key});

  /// The person on the band; none while loading or when the profile cannot be read.
  final Widget? header;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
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
                DecoratedBox(
                  key: const ValueKey('profile-band'),
                  decoration: BoxDecoration(
                    color: tokens.blueCard,
                    borderRadius: BorderRadius.circular(AppFriends.bandRadius),
                    border: Border.all(color: tokens.blueCardEdge),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            RoundIconButton(
                              icon: AppIcons.back,
                              tooltip: AppStrings.back,
                              variant: RoundIconVariant.onDark,
                              onPressed: () => context.go(AppRoutes.friends),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                AppStrings.profileTitle,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: AppColors.onNavy),
                              ),
                            ),
                            IconTheme.merge(
                              data: const IconThemeData(color: AppColors.onNavy),
                              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                            ),
                          ],
                        ),
                        if (header case final person?) ...[
                          const SizedBox(height: AppSpacing.sm),
                          person,
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  ),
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

/// The person on the band: their big mascot in its outfit, name and [subtitle]. With [onOpen]
/// the mascot is a button to their photos, ringed like on the feed's band.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.profile,
    required this.subtitle,
    this.mood = MascotMood.happy,
    this.ring = AppFriends.plainRing,
    this.onOpen,
    this.openLabel,
    super.key,
  });

  final ShareProfile profile;
  final String subtitle;
  final MascotMood mood;
  final Color ring;
  final VoidCallback? onOpen;

  /// What screen readers say for the mascot when it opens the photos.
  final String? openLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mascot = FriendAvatar(
      profile,
      key: const ValueKey('profile-mascot'),
      size: AppFriends.profileMascot,
      mood: mood,
      ring: ring,
      bob: mood != MascotMood.sleeping,
    );
    return Column(
      children: [
        if (onOpen case final open?)
          Semantics(
            container: true,
            button: true,
            label: openLabel,
            excludeSemantics: true,
            child: Pressable(onTap: open, child: mascot),
          )
        else
          mascot,
        const SizedBox(height: AppSpacing.sm),
        Text(
          profile.shareName,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy),
        ),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.onNavySecondary),
        ),
      ],
    );
  }
}

/// A titled part of a profile: Cột mốc, Khoảnh khắc.
class ProfileSection extends StatelessWidget {
  const ProfileSection({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}

/// A milestone as a highlight circle.
typedef HighlightItem = ({String id, String title, MilestoneCategory category});

/// Milestones as highlight circles in a row that scrolls sideways; a tap opens one.
class Highlights extends StatelessWidget {
  const Highlights({required this.items, required this.onOpen, super.key});

  final List<HighlightItem> items;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Semantics(
                container: true,
                button: true,
                label: AppStrings.profileHighlight(item.title),
                excludeSemantics: true,
                child: Pressable(
                  key: ValueKey('highlight-${item.id}'),
                  onTap: () => onOpen(item.id),
                  child: SizedBox(
                    width: AppFriends.highlightWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HighlightCircle(item.category),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The category's icon on sea blue in a sun ring.
class HighlightCircle extends StatelessWidget {
  const HighlightCircle(this.category, {super.key});

  final MilestoneCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppFriends.highlight,
      height: AppFriends.highlight,
      padding: const EdgeInsets.all(AppFriends.avatarRing),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppFriends.highlightRing, width: AppFriends.avatarRing),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppTokens.of(context).blueCard),
        child: Center(
          child: Icon(
            milestoneIcon(category),
            color: AppColors.onNavy,
            size: AppFriends.highlightIcon,
          ),
        ),
      ),
    );
  }
}

/// The top of a milestone's sheet: its circle, title and [detail].
class HighlightHead extends StatelessWidget {
  const HighlightHead({
    required this.category,
    required this.title,
    required this.detail,
    super.key,
  });

  final MilestoneCategory category;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        HighlightCircle(category),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              FriendsHint(detail),
            ],
          ),
        ),
      ],
    );
  }
}

/// Photos as 3:4 tiles, newest first as given, each with its minutes (or "Cột mốc") on a pill.
class MomentGrid extends StatelessWidget {
  const MomentGrid({
    required this.photos,
    required this.onOpen,
    this.keyPrefix = 'moment',
    super.key,
  });

  final List<FriendPhoto> photos;
  final ValueChanged<FriendPhoto> onOpen;

  /// Tiles are keyed `<keyPrefix>-<photo id>`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: AppFriends.gridColumns,
      mainAxisSpacing: AppFriends.gridGap,
      crossAxisSpacing: AppFriends.gridGap,
      childAspectRatio: AppFriends.thumbAspect,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        for (final photo in photos)
          Semantics(
            container: true,
            button: true,
            label: labelText(photo.label),
            excludeSemantics: true,
            child: Pressable(
              key: ValueKey('$keyPrefix-${photo.id}'),
              onTap: () => onOpen(photo),
              child: ClipRRect(
                borderRadius: AppRadius.inputBorder,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FriendImage(photo, description: labelText(photo.label)),
                    Positioned(
                      left: AppSpacing.xs,
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                      child: Align(alignment: Alignment.bottomLeft, child: _ThumbPill(photo.label)),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThumbPill extends StatelessWidget {
  const _ThumbPill(this.label);

  final PhotoLabel label;

  @override
  Widget build(BuildContext context) {
    final session = label.kind == LabelKind.session;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppFriends.photoChip,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              session ? AppIcons.clock : AppIcons.goal,
              size: AppFriends.thumbIcon,
              color: AppColors.onNavy,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                session ? AppStrings.minutes(label.minutes) : AppStrings.profileMilestones,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onNavy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
