// 6.4 A group's page (spec 038 T111, board WebGroup): the achievements with this student's state on
// each, how a title is earned, who earned one lately, and, for admins, the queue. The only number
// shown about the group is its member count (FR-064). No chat, no posts, no ranking.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../services/groups_service.dart';
import '../../theme/web_theme.dart';
import '../friends/web_friend_dialogs.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';
import 'web_claim_dialog.dart';
import 'web_group_admin.dart';
import 'web_group_parts.dart';
import 'web_groups_screen.dart';
import 'web_review_dialog.dart';

class WebGroupScreen extends ConsumerWidget {
  const WebGroupScreen({required this.gid, super.key});

  final String gid;

  @override
  Widget build(BuildContext context, WidgetRef ref) => WebSharingGate(
    title: WebGroups.title,
    builder: (me) {
      final p = WebPalette.of(context);
      final soft = WebType.body(15, color: p.ink2);
      final page = ref.watch(groupPageProvider(gid));
      Widget message(List<Widget> children) => WebPage(
        title: WebGroups.title,
        action: const WebSocialSwitch(groups: true),
        children: [
          WebSheet(
            child: SizedBox(
              width: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
        ],
      );
      return page.when(
        skipLoadingOnReload: true,
        loading: () => message([Text(WebGroups.loading, style: soft)]),
        error: (error, _) => message([
          Text(webFriendsError(error), style: soft),
          const SizedBox(height: 12),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () => ref.invalidate(groupPageProvider(gid)),
          ),
        ]),
        data: (data) => data == null
            ? message([
                Text(WebGroups.gone, style: soft),
                const SizedBox(height: 12),
                WebButton(
                  label: WebGroups.openGroups,
                  onPressed: () => context.go(WebRoutes.groups),
                ),
              ])
            : _Group(page: data, me: me),
      );
    },
  );
}

class _Group extends ConsumerWidget {
  const _Group({required this.page, required this.me});

  final GroupPage page;
  final ShareProfile me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final notice = ref.watch(webFriendsNoticeProvider);
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < WebConfig.narrowBreakpoint;
    final group = page.group;
    // People blocked or reported are not shown (ADR-0019: reporting and blocking everywhere).
    final people = ref.watch(friendsOverviewProvider).value;
    final hidden = {
      for (final entry in people?.blocked ?? const <BlockEntry>[]) entry.uid,
      ...FriendsRules.reportedPeople(people?.reports ?? const []),
    };
    final awards = [
      for (final award in page.awards)
        if (!hidden.contains(award.uid)) award,
    ];
    final queue = [
      for (final claim in page.pending)
        if (!hidden.contains(claim.claimantUid)) claim,
    ];

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (page.isAdmin) ...[
          Builder(
            builder: (context) => WebButton(
              label: WebGroups.invite,
              kind: WebButtonKind.outline,
              onPressed: () => showWebInvite(context, page),
            ),
          ),
          Builder(
            builder: (context) => WebButton(
              label: WebGroups.manage,
              kind: WebButtonKind.outline,
              onPressed: () => showWebMembers(context, group.id),
            ),
          ),
        ],
        Builder(
          builder: (context) => WebButton(
            label: WebGroups.leave,
            kind: WebButtonKind.link,
            onPressed: () => webLeaveGroup(context, ref, page),
          ),
        ),
      ],
    );
    final identity = Row(
      children: [
        WebGroupBadge(name: group.name, color: group.color, size: 72),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(group.name, style: WebType.display(28, color: p.ink)),
              ),
              Text(WebGroups.members(group.memberCount), style: soft),
            ],
          ),
        ),
      ],
    );
    final header = WebSheet(
      semanticLabel: group.name,
      padding: const EdgeInsets.all(22),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 14), actions],
            )
          : Row(
              children: [
                Expanded(child: identity),
                actions,
              ],
            ),
    );

    final columns = narrow
        ? 1
        : width < 1200
        ? 2
        : 3;
    final cards = [
      for (final achievement in page.achievements)
        _AchievementCard(page: page, me: me, achievement: achievement),
    ];

    final how = WebSheet(
      semanticLabel: WebGroups.howTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WebGroups.howTitle, style: WebType.display(20, color: p.ink)),
          const SizedBox(height: 8),
          for (final (i, step) in WebGroups.how.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${i + 1}. $step', style: WebType.body(14, color: p.ink)),
            ),
          const SizedBox(height: 6),
          Text(WebGroups.howNote, style: soft),
          const SizedBox(height: 6),
          Text(WebGroups.visualMatch, style: soft),
        ],
      ),
    );
    final recent = WebSheet(
      semanticLabel: WebGroups.recent,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(WebGroups.recent, style: WebType.display(20, color: p.ink)),
            const SizedBox(height: 8),
            if (awards.isEmpty) Text(WebGroups.recentNone, style: soft),
            for (final award in awards)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    WebItemPicture(itemId: award.itemId, size: 52),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            WebGroups.recentLine(award.name, award.title),
                            style: WebType.body(14, color: p.ink),
                          ),
                          Text(WebGroups.itemLine(webItemName(award.itemId)), style: soft),
                        ],
                      ),
                    ),
                    if (award.uid != page.me)
                      IconButton(
                        tooltip: WebMoments.options(award.name),
                        icon: const Icon(Icons.more_horiz_rounded),
                        onPressed: () =>
                            showWebPersonActions(context, ref, uid: award.uid, name: award.name),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final admin = page.isAdmin
        ? WebSheet(
            semanticLabel: WebGroups.queue,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(WebGroups.queue, style: WebType.display(20, color: p.ink)),
                  Text(WebGroups.queueOnly, style: soft),
                  const SizedBox(height: 8),
                  if (queue.isEmpty) Text(WebGroups.queueNone, style: soft),
                  for (final claim in queue)
                    Builder(
                      builder: (context) {
                        final achievement = page.achievements
                            .where((a) => a.id == claim.achievementId)
                            .firstOrNull;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              WebAvatar(name: claim.claimantName, uid: claim.claimantUid, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${claim.claimantName} · ${achievement?.title ?? ''}\n'
                                  '${webDay(claim.createdAt)}',
                                  style: WebType.body(14, color: p.ink),
                                ),
                              ),
                              if (achievement != null)
                                WebButton(
                                  label: WebGroups.review,
                                  semanticLabel: '${WebGroups.review}: ${claim.claimantName}',
                                  onPressed: () => showWebReview(
                                    context,
                                    group: group,
                                    claim: claim,
                                    achievement: achievement,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          )
        : null;

    return WebPage(
      title: WebGroups.title,
      action: const WebSocialSwitch(groups: true),
      children: [
        WebStatus(notice, isError: false),
        if (notice != null) const SizedBox(height: 10),
        header,
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(WebGroups.hanging, style: WebType.display(24, color: p.ink)),
            Text(WebGroups.hangingNote, style: soft),
          ],
        ),
        if (!page.canClaim) ...[
          const SizedBox(height: 8),
          Text(WebGroups.needAdmins, style: WebType.body(14, color: p.warn)),
        ],
        const SizedBox(height: 14),
        if (cards.isEmpty) Text(WebGroups.noAchievements, style: soft),
        LayoutBuilder(
          builder: (context, constraints) {
            final each = (constraints.maxWidth - (columns - 1) * WebSpacing.gap) / columns;
            return Wrap(
              spacing: WebSpacing.gap,
              runSpacing: WebSpacing.gap,
              children: [for (final card in cards) SizedBox(width: each, child: card)],
            );
          },
        ),
        if (page.isAdmin) ...[
          const SizedBox(height: 12),
          Builder(
            builder: (context) => WebButton(
              label: WebGroups.addAchievement,
              kind: WebButtonKind.outline,
              icon: Icons.add_rounded,
              onPressed: () => showWebAchievement(context, group.id),
            ),
          ),
        ],
        const SizedBox(height: WebSpacing.gap),
        if (narrow)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (admin != null) ...[admin, const SizedBox(height: WebSpacing.gap)],
              recent,
              const SizedBox(height: WebSpacing.gap),
              how,
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: how),
              const SizedBox(width: WebSpacing.gap),
              Expanded(child: recent),
              if (admin != null) ...[const SizedBox(width: WebSpacing.gap), Expanded(child: admin)],
            ],
          ),
      ],
    );
  }
}

class _AchievementCard extends ConsumerWidget {
  const _AchievementCard({required this.page, required this.me, required this.achievement});

  final GroupPage page;
  final ShareProfile me;
  final Achievement achievement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final claim = page.mine[achievement.id];
    final gid = page.group.id;
    void reload() => ref.invalidate(groupPageProvider(gid));

    Widget claimButton(String label) => Builder(
      builder: (context) => WebButton(
        label: label,
        semanticLabel: '$label: ${achievement.title}',
        kind: WebButtonKind.accent,
        onPressed: page.canClaim
            ? () => showWebClaim(
                context,
                group: page.group,
                achievement: achievement,
                myName: me.shareName,
                coverMore: claim?.rejectReason == RejectReason.uncovered,
              )
            : null,
      ),
    );

    final List<Widget> state = switch (claim?.status) {
      ClaimStatus.pending => [
        Text(
          WebGroups.pending,
          style: WebType.body(15, weight: FontWeight.w700, color: p.blue),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (context) => WebButton(
            label: WebGroups.withdraw,
            semanticLabel: '${WebGroups.withdraw}: ${achievement.title}',
            kind: WebButtonKind.outline,
            onPressed: () async {
              final sure = await webConfirm(
                context,
                title: WebGroups.withdrawTitle,
                message: WebGroups.withdrawBody,
                confirm: WebGroups.withdraw,
              );
              final service = ref.read(groupsServiceProvider);
              if (sure && service != null) {
                await webGroupRun(
                  ref,
                  () => service.store.withdrawClaim(gid, claim!),
                  after: reload,
                );
              }
            },
          ),
        ),
      ],
      ClaimStatus.approved => [
        Text(
          WebGroups.got(webDay(claim!.decidedAt ?? ref.watch(clockProvider)())),
          style: WebType.body(15, weight: FontWeight.w700, color: p.blue),
        ),
      ],
      ClaimStatus.rejected => [
        Text(
          WebGroups.rejected(
            WebGroups.reasons[claim!.rejectReason?.wire] ?? AppStrings.reportOther,
          ),
          textAlign: TextAlign.center,
          style: WebType.body(14, weight: FontWeight.w600, color: p.warn),
        ),
        if (claim.rejectReason == RejectReason.uncovered) ...[
          const SizedBox(height: 4),
          Text(WebGroups.coverMore, textAlign: TextAlign.center, style: soft),
        ],
        const SizedBox(height: 8),
        claimButton(WebGroups.resend),
      ],
      _ => [claimButton(WebGroups.claim)],
    };

    return WebSheet(
      semanticLabel: achievement.title,
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            WebItemPicture(itemId: achievement.itemId),
            const SizedBox(height: 12),
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              style: WebType.display(20, color: p.ink),
            ),
            const SizedBox(height: 4),
            Text(webRuleText(achievement), textAlign: TextAlign.center, style: soft),
            const SizedBox(height: 6),
            Text(
              WebGroups.itemLine(webItemName(achievement.itemId)),
              style: WebType.body(13, weight: FontWeight.w600, color: p.ink),
            ),
            const SizedBox(height: 14),
            ...state,
            if (page.isAdmin) ...[
              const SizedBox(height: 6),
              Wrap(
                children: [
                  Builder(
                    builder: (context) => WebButton(
                      label: WebGroups.editAchievement,
                      semanticLabel: '${WebGroups.editAchievement}: ${achievement.title}',
                      kind: WebButtonKind.link,
                      onPressed: () => showWebAchievement(context, gid, existing: achievement),
                    ),
                  ),
                  Builder(
                    builder: (context) => WebButton(
                      label: WebGroups.deleteAchievement,
                      semanticLabel: '${WebGroups.deleteAchievement}: ${achievement.title}',
                      kind: WebButtonKind.link,
                      onPressed: () async {
                        final sure = await webConfirm(
                          context,
                          title: WebGroups.deleteAchievementTitle,
                          message: WebGroups.deleteAchievementBody,
                          confirm: WebGroups.deleteAchievement,
                        );
                        final service = ref.read(groupsServiceProvider);
                        if (sure && service != null) {
                          await webGroupRun(
                            ref,
                            () => service.store.deleteAchievement(gid, achievement.id),
                            after: reload,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
