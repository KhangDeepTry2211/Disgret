// 6.4 The top of the Bạn bè feed as a sea band (lead, 2026-12-06: "Rạn san hô của nhóm",
// docs/superpowers/specs/2026-12-06-friends-reef-design.md): the title, add-friend and camera,
// then "Bạn" and each friend as their own mascot. A friend with a photo in the feed is awake: in a
// sun ring, like a story ring, while one of them has not been opened in the story viewer, in a pale
// ring once all have. The others sleep. Never a number.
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
  const ReefBand({
    required this.account,
    required this.overview,
    required this.photos,
    this.viewed = const {},
    super.key,
  });

  final FriendAccount account;
  final FriendsOverview? overview;

  /// The feed's photos still showing; their owners are awake.
  final List<FriendPhoto> photos;

  /// Ids of photos already shown in the story viewer.
  final Set<String> viewed;

  /// Friends with a photo not opened yet first, then those whose photos were all opened (each
  /// group by newest photo), then the others in the overview's order. The story viewer moves on
  /// in this order too.
  static List<String> order(List<String> friends, List<FriendPhoto> photos, Set<String> viewed) {
    final newest = <String, DateTime>{};
    final fresh = <String>{};
    for (final photo in photos) {
      final seen = newest[photo.owner];
      if (seen == null || photo.createdAt.isAfter(seen)) newest[photo.owner] = photo.createdAt;
      if (!viewed.contains(photo.id)) fresh.add(photo.owner);
    }
    int byNewest(String a, String b) => newest[b]!.compareTo(newest[a]!);
    return [
      ...[
        for (final uid in friends)
          if (fresh.contains(uid)) uid,
      ]..sort(byNewest),
      ...[
        for (final uid in friends)
          if (newest.containsKey(uid) && !fresh.contains(uid)) uid,
      ]..sort(byNewest),
      for (final uid in friends)
        if (!newest.containsKey(uid)) uid,
    ];
  }

  /// Friends with a photo not opened yet, in the band's order.
  static List<String> withNews(List<String> friends, List<FriendPhoto> photos, Set<String> viewed) {
    final fresh = {
      for (final photo in photos)
        if (!viewed.contains(photo.id)) photo.owner,
    };
    return [
      for (final uid in order(friends, photos, viewed))
        if (fresh.contains(uid)) uid,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final theme = Theme.of(context);
    final people = overview;
    final owners = {for (final photo in photos) photo.owner};
    final fresh = {
      for (final photo in photos)
        if (!viewed.contains(photo.id)) photo.owner,
    };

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
                    push: false,
                  ),
                  if (people != null)
                    for (final uid in order(people.friends, photos, viewed))
                      _Mate(
                        key: ValueKey('reef-mate-$uid'),
                        profile: people.profiles[uid],
                        name: personName(people.profiles[uid]),
                        semantics: owners.contains(uid)
                            ? AppStrings.reefMoments(
                                personName(people.profiles[uid]),
                                news: fresh.contains(uid),
                              )
                            : AppStrings.reefAsleep(personName(people.profiles[uid])),
                        ring: fresh.contains(uid)
                            ? AppFriends.newRing
                            : owners.contains(uid)
                            ? AppFriends.plainRing
                            : AppColors.transparent,
                        ringKey: fresh.contains(uid) ? ValueKey('reef-ring-$uid') : null,
                        awake: owners.contains(uid),
                        route: owners.contains(uid)
                            ? AppRoutes.friendMoments(uid)
                            : AppRoutes.friendProfile(uid),
                        push: owners.contains(uid),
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
    required this.push,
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

  /// The story viewer is pushed over the tab, so closing it comes back here; profiles stay in
  /// the tab.
  final bool push;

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
          onTap: () => push ? context.push(route) : context.go(route),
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
