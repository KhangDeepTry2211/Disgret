// 6.4 "Khoảnh khắc" on the web (spec 038 T080 to T085, board WebFriends): the phone's friend photo
// sharing (spec 034, ADR-0019) in the browser. People on the left, one bounded feed in the middle,
// today's pictures and your own on the right. Nothing listens in the background; "Làm mới" loads
// the page again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../data/moment_feed.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/account_providers.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../account/web_accounts_phase.dart';
import '../account/web_profile_form.dart';
import '../data/web_dates.dart';
import '../groups/web_group_parts.dart';
import '../groups/web_groups_screen.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_capture_dialog.dart';
import 'web_friend_dialogs.dart';
import 'web_friend_parts.dart';
import 'web_moment_viewer.dart';
import 'web_people_panel.dart';

/// Below this width the three columns stack, the feed first.
const double _wide = 1200;

class WebFriendsScreen extends ConsumerWidget {
  const WebFriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(webAccountsPhaseProvider);
    final account = ref.watch(accountStateProvider);
    final joined = ref.watch(friendAccountProvider);
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);

    Widget card(List<Widget> children) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: WebSheet(
        semanticLabel: WebMoments.title,
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ),
    );
    Widget page(Widget child, {Widget? action}) => WebPage(
      title: WebMoments.title,
      titleTrailing: WebMoments.subtitle,
      action: action,
      children: [child],
    );

    if (phase != WebAccountsPhase.ready) {
      return page(card([Text(webAccountsPhaseText(phase), style: soft)]));
    }
    if (!account.isSignedIn) {
      return page(
        card([
          Text(WebMoments.signInFirst, style: soft),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              WebButton(
                label: AppStrings.accountSignIn,
                onPressed: () => context.go(WebRoutes.signIn),
              ),
              WebButton(
                label: AppStrings.accountSignUp,
                kind: WebButtonKind.outline,
                onPressed: () => context.go(WebRoutes.signUp),
              ),
            ],
          ),
        ]),
      );
    }
    return joined.when(
      skipLoadingOnReload: true,
      loading: () => page(card([Text(WebMoments.loading, style: soft)])),
      error: (error, _) => page(card(_problem(ref, p, error))),
      data: (me) {
        if (me == null) {
          return page(
            card([
              Text(AppStrings.consentTitle, style: WebType.display(24, color: p.ink)),
              const SizedBox(height: 12),
              WebProfileForm(
                onDone: ref.read(friendsActionsProvider).reload,
                onCancel: () => context.go(WebRoutes.today),
              ),
            ]),
          );
        }
        return page(
          _Moments(me: me.profile),
          action: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const WebSocialSwitch(groups: false),
              WebButton(
                label: WebMoments.refresh,
                kind: WebButtonKind.outline,
                icon: Icons.refresh_rounded,
                onPressed: () {
                  ref.read(webMomentIndexProvider.notifier).open(0);
                  ref.read(webFriendsNoticeProvider.notifier).show(null);
                  ref.invalidate(myPhotosProvider);
                  ref.invalidate(awardCardsProvider);
                  ref.read(friendsActionsProvider).refresh();
                },
              ),
              Builder(
                builder: (context) => WebButton(
                  label: WebMoments.take,
                  kind: WebButtonKind.accent,
                  icon: Icons.photo_camera_outlined,
                  onPressed: () => showWebCapture(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static List<Widget> _problem(WidgetRef ref, WebPalette p, Object error) => [
    Semantics(
      liveRegion: true,
      child: Text(webFriendsError(error), style: WebType.body(15, color: p.ink2)),
    ),
    const SizedBox(height: 14),
    WebButton(
      label: WebAccount.retry,
      kind: WebButtonKind.outline,
      onPressed: ref.read(friendsActionsProvider).reload,
    ),
  ];
}

class _Moments extends ConsumerWidget {
  const _Moments({required this.me});

  final ShareProfile me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);
    final overview = ref.watch(friendsOverviewProvider);
    final feed = ref.watch(friendsFeedProvider);
    final notice = ref.watch(webFriendsNoticeProvider);
    final error = overview.error ?? feed.error;
    final people = overview.value;
    final data = feed.value;
    if (people == null || data == null) {
      return WebSheet(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: error == null
                ? [Text(WebMoments.loading, style: soft)]
                : WebFriendsScreen._problem(ref, p, error),
          ),
        ),
      );
    }
    // Whatever was loaded earlier, an expired or reported moment is not shown (FR-041).
    final now = ref.watch(clockProvider)();
    final friends = people.friends.toSet();
    final photos = [
      for (final photo in data.page.photos)
        if (!photo.expiredAt(now) && friends.contains(photo.owner)) photo,
    ];
    final names = {for (final uid in people.profiles.keys) uid: people.nameOf(uid)};
    final feedPage = MomentFeed.merge(
      photos: FeedPage(photos, more: data.page.more),
      cards: ref.watch(awardCardsProvider).value ?? const <AwardCard>[],
      friends: friends,
      reports: people.reports,
      now: now,
    );
    final moments = feedPage.moments;

    final Widget middle;
    if (people.friends.isEmpty) {
      middle = _message(p, AppStrings.feedNoFriends, AppStrings.feedNoFriendsHint);
    } else if (data.allRefused && moments.isEmpty) {
      middle = _message(p, AppStrings.feedRefused, AppStrings.feedRefusedHint);
    } else {
      middle = WebMomentViewer(page: feedPage, mine: data.mine, names: names);
    }
    final left = WebPeoplePanel(people: people, moments: moments, me: me);
    final right = _Side(moments: moments, names: names);

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebStatus(notice, isError: false),
          if (notice != null) const SizedBox(height: 10),
          if (constraints.maxWidth >= _wide - 2 * WebSpacing.gutter)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 300, child: left),
                const SizedBox(width: WebSpacing.gap),
                Expanded(child: middle),
                const SizedBox(width: WebSpacing.gap),
                SizedBox(width: 330, child: right),
              ],
            )
          else
            Column(
              children: [
                middle,
                const SizedBox(height: WebSpacing.gap),
                right,
                const SizedBox(height: WebSpacing.gap),
                left,
              ],
            ),
        ],
      ),
    );
  }

  static Widget _message(WebPalette p, String title, String body) => WebSheet(
    semanticLabel: title,
    child: SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WebType.display(22, color: p.ink)),
          const SizedBox(height: 8),
          Text(body, style: WebType.body(15, color: p.ink2)),
        ],
      ),
    ),
  );
}

class _Side extends ConsumerWidget {
  const _Side({required this.moments, required this.names});

  final List<Moment> moments;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final mine = ref.watch(myPhotosProvider).value ?? const <FriendPhoto>[];
    return WebSheet(
      semanticLabel: WebMoments.today,
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(WebMoments.today, style: WebType.display(22, color: p.ink)),
            const SizedBox(height: 12),
            if (moments.isEmpty)
              Text(WebMoments.todayNothing, style: soft)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < moments.length; i++)
                    WebPressable(
                      semanticLabel: switch (moments[i]) {
                        PhotoMoment(:final photo) =>
                          '${AppStrings.photoOf(names[photo.owner] ?? '')}, ${i + 1}',
                        AwardMoment(:final card) =>
                          '${WebGroups.awardLabel(names[card.owner] ?? card.ownerName, card.title)}, ${i + 1}',
                      },
                      radius: WebRadius.row,
                      onTap: () => ref.read(webMomentIndexProvider.notifier).open(i),
                      builder: (context, hovered) => SizedBox(
                        width: 86,
                        height: 90,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(WebRadius.row),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              switch (moments[i]) {
                                PhotoMoment(:final photo) => WebMomentImage(
                                  photo: photo,
                                  label: '',
                                ),
                                AwardMoment(:final card) => ExcludeSemantics(
                                  child: WebItemPicture(itemId: card.itemId, size: 86),
                                ),
                              },
                              Positioned(
                                left: 6,
                                bottom: 6,
                                child: WebAvatar(
                                  name: names[moments[i].owner] ?? '',
                                  uid: moments[i].owner,
                                  size: 24,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Text(WebMoments.todayNote, style: WebType.body(13, color: p.ink2)),
            Divider(height: 28, color: p.rule),
            Text(
              WebMoments.mine,
              style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
            ),
            const SizedBox(height: 8),
            if (mine.isEmpty) Text(WebMoments.mineNothing, style: soft),
            for (final photo in mine.take(6))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: WebPressable(
                  semanticLabel:
                      '${WebMoments.mine}, ${WebMoments.postedAt(WebDates.time(photo.createdAt))}',
                  radius: WebRadius.row,
                  onTap: () => showWebOwnPhoto(context, photo, names),
                  builder: (context, hovered) => Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: hovered ? p.blueTint : const Color(0x00000000),
                      borderRadius: BorderRadius.circular(WebRadius.row),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(WebRadius.control),
                            child: WebMomentImage(photo: photo, label: ''),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                WebMoments.postedAt(WebDates.time(photo.createdAt)),
                                style: WebType.body(14, color: p.ink),
                              ),
                              if (photo.expiredAt(ref.watch(clockProvider)()))
                                Text(WebMoments.expired, style: WebType.body(13, color: p.ink2)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
