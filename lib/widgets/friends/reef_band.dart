// 6.4 The top of the Bạn bè feed as a sea band (lead, 2026-12-06: "Rạn san hô của nhóm",
// docs/superpowers/specs/2026-12-06-friends-reef-design.md): the title, add-friend and camera,
// then "Bạn" and each friend as their own mascot. A friend with a photo in the feed is awake in a
// sun ring, like a story ring; the others sleep. Never a number.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../router/app_router.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../ui/ui.dart';
import 'friend_widgets.dart';

class ReefBand extends StatelessWidget {
  const ReefBand({required this.account, required this.overview, required this.photos, super.key});

  final FriendAccount account;
  final FriendsOverview? overview;

  /// The feed's photos still showing; their owners are awake.
  final List<FriendPhoto> photos;

  /// Friends with a photo first, newest photo first, then the others in the overview's order.
  static List<String> order(List<String> friends, List<FriendPhoto> photos) {
    final newest = <String, DateTime>{};
    for (final photo in photos) {
      final seen = newest[photo.owner];
      if (seen == null || photo.createdAt.isAfter(seen)) newest[photo.owner] = photo.createdAt;
    }
    final awake = [
      for (final uid in friends)
        if (newest.containsKey(uid)) uid,
    ]..sort((a, b) => newest[b]!.compareTo(newest[a]!));
    return [
      ...awake,
      for (final uid in friends)
        if (!newest.containsKey(uid)) uid,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final theme = Theme.of(context);
    final people = overview;
    final owners = {for (final photo in photos) photo.owner};

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.blueCard,
        borderRadius: BorderRadius.circular(AppFriends.bandRadius),
        border: Border.all(color: tokens.blueCardEdge),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.friendsTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(color: AppColors.onNavy),
                  ),
                ),
                RoundIconButton(
                  icon: AppIcons.addFriend,
                  tooltip: AppStrings.friendsAdd,
                  variant: RoundIconVariant.onDark,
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
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: AppFriends.rowHeight,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _Mate(
                    key: const ValueKey('reef-mate-me'),
                    profile: account.profile,
                    name: AppStrings.friendsMe,
                    semantics: AppStrings.friendsOpenProfile(AppStrings.friendsMe),
                    ring: AppFriends.plainRing,
                    awake: true,
                    route: AppRoutes.friendsMe,
                  ),
                  if (people != null)
                    for (final uid in order(people.friends, photos))
                      _Mate(
                        key: ValueKey('reef-mate-$uid'),
                        profile: people.profiles[uid],
                        name: personName(people.profiles[uid]),
                        semantics: AppStrings.reefMate(
                          personName(people.profiles[uid]),
                          news: owners.contains(uid),
                        ),
                        ring: owners.contains(uid) ? AppFriends.newRing : AppColors.transparent,
                        ringKey: owners.contains(uid) ? ValueKey('reef-ring-$uid') : null,
                        awake: owners.contains(uid),
                        route: AppRoutes.friendProfile(uid),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One mascot on the band with the name under it; the whole of it is one button.
class _Mate extends StatelessWidget {
  const _Mate({
    required this.profile,
    required this.name,
    required this.semantics,
    required this.ring,
    required this.awake,
    required this.route,
    this.ringKey,
    super.key,
  });

  final ShareProfile? profile;
  final String name;
  final String semantics;
  final Color ring;
  final Key? ringKey;
  final bool awake;
  final String route;

  @override
  Widget build(BuildContext context) {
    final avatar = FriendAvatar(
      profile,
      mood: awake ? MascotMood.happy : MascotMood.sleeping,
      ring: ring,
      bob: awake,
    );
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Semantics(
        container: true,
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: Pressable(
          onTap: () => context.go(route),
          child: SizedBox(
            width: AppFriends.avatar + AppSpacing.xs,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ringKey case final key?) KeyedSubtree(key: key, child: avatar) else avatar,
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  key: const ValueKey('reef-name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: awake ? AppColors.onNavy : AppColors.onNavySecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
