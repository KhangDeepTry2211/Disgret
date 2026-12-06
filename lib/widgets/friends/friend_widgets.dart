// 6.4 Shared pieces of the friends screens (spec 034, Feed and Profile boards): avatars, labels,
// photos with their app-made label, and the "cannot load" state.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/mascot_mood.dart';
import '../../data/mascot_species.dart';
import '../../data/models/friends.dart';
import '../../data/models/milestone.dart';
import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../router/app_router.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../mascot/companion_view.dart';
import '../ui/ui.dart';

String categoryText(MilestoneCategory category) => switch (category) {
  MilestoneCategory.study => AppStrings.labelCategoryStudy,
  MilestoneCategory.health => AppStrings.labelCategoryHealth,
  MilestoneCategory.work => AppStrings.labelCategoryWork,
  MilestoneCategory.personal => AppStrings.labelCategoryPersonal,
};

String labelText(PhotoLabel label) => label.kind == LabelKind.session
    ? AppStrings.labelSession(label.minutes)
    : AppStrings.labelMilestone(categoryText(label.category));

/// The name shown for a person whose profile cannot be read.
String personName(ShareProfile? profile) => profile?.shareName ?? AppStrings.unknownPerson;

/// A person as their mascot in a ring. Decoration: put the name next to it.
class FriendAvatar extends StatelessWidget {
  const FriendAvatar(
    this.profile, {
    this.size = AppFriends.avatar,
    this.mood = MascotMood.happy,
    this.ring,
    this.bob = false,
    super.key,
  });

  final ShareProfile? profile;
  final double size;

  /// Asleep ([MascotMood.sleeping]) on the sea band when the friend has no photo in the feed.
  final MascotMood mood;

  /// The ring's colour; the theme's secondary colour when not given.
  final Color? ring;
  final bool bob;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final species = MascotSpecies.values.asNameMap()[profile?.mascot ?? ''] ?? MascotSpecies.gret;
    final outfit = <OutfitSlot, String>{
      for (final id in profile?.worn.values ?? const <String>[])
        if (GretCornerCatalog.itemById(id) case final item?) item.slot: item.asset,
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(AppFriends.avatarRing * 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surface,
          border: Border.all(color: ring ?? scheme.secondary, width: AppFriends.avatarRing),
        ),
        child: FittedBox(
          child: CompanionView(
            mood: mood,
            species: species,
            outfit: outfit,
            size: AppFriends.avatar,
            bob: bob,
            described: false,
          ),
        ),
      ),
    );
  }
}

/// A dark pill laid over a photo.
class PhotoChip extends StatelessWidget {
  const PhotoChip({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppFriends.photoChip,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.onNavy),
          child: IconTheme.merge(
            data: const IconThemeData(color: AppColors.onNavy, size: AppButton.iconGlyph),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The activity label on a photo, as a sun sticker (2026-12-06: "Rạn san hô của nhóm"), the same
/// in the feed, the send preview and the profile.
class LabelChip extends StatelessWidget {
  const LabelChip(this.label, {super.key});

  final PhotoLabel label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppFriends.sticker,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              label.kind == LabelKind.session ? AppIcons.clock : AppIcons.goal,
              color: AppFriends.onSticker,
              size: AppButton.iconGlyph,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                labelText(label),
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: AppFriends.onSticker),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A photo from the phone's copy or downloaded once; fills its box.
class FriendImage extends ConsumerWidget {
  const FriendImage(this.photo, {required this.description, super.key});

  final FriendPhoto photo;

  /// Read by screen readers.
  final String description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tint = AppTokens.of(context).tint;
    Widget missing(String label) => ColoredBox(
      color: tint,
      child: Center(child: Icon(AppIcons.brokenPhoto, semanticLabel: label)),
    );
    return ref
        .watch(friendImageProvider(photo))
        .when(
          loading: () => ColoredBox(color: tint, child: const SizedBox.expand()),
          error: (_, _) => missing(AppStrings.photoLoadFailed),
          data: (bytes) => bytes == null
              ? missing(AppStrings.photoLoadFailed)
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  gaplessPlayback: true,
                  semanticLabel: description,
                  errorBuilder: (_, _, _) => missing(AppStrings.photoLoadFailed),
                ),
        );
  }
}

/// Online screens that could not load: no network, or the sign-in expired.
class FriendsProblem extends StatelessWidget {
  const FriendsProblem({required this.error, required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final signIn = error is AuthFailure;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.offline, size: AppSpacing.xxl),
          const SizedBox(height: AppSpacing.md),
          Text(
            signIn ? AppStrings.friendsSignInAgain : AppStrings.friendsOffline,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          GradientPillButton(
            label: signIn ? AppStrings.accountSignIn : AppStrings.friendsRetry,
            height: AppButton.compact,
            onPressed: signIn ? () => context.push(AppRoutes.accountSignIn) : onRetry,
          ),
        ],
      ),
    );
  }
}

/// A quiet note inside a card: an empty list, a hint.
class FriendsNote extends StatelessWidget {
  const FriendsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
