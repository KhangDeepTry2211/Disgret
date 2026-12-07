// 6.4 + 6.5 The student's own page (spec 038 T114, board WebProfile): Dizzy with the worn rewards,
// the share name and username, and each group with the titles earned there, worn or not. Only the
// owner sees it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';
import 'web_group_parts.dart';

class WebProfileScreen extends ConsumerWidget {
  const WebProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = WebButton(
      label: WebGroups.settings,
      kind: WebButtonKind.outline,
      icon: Icons.tune_rounded,
      onPressed: () => context.go(WebRoutes.settings),
    );
    // Without an account there is no profile to show, but settings stay one press away.
    return WebSharingGate(
      title: WebGroups.profileTitle,
      builder: (me) => _Profile(me: me, settings: settings),
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile({required this.me, required this.settings});

  final ShareProfile me;
  final Widget settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final titles = ref.watch(myTitlesProvider);
    final groups = ref.watch(myGroupsProvider).value ?? const <StudyGroup>[];
    final worn = ref.watch(wornItemsProvider);
    final notice = ref.watch(webFriendsNoticeProvider);
    final all = titles.value ?? const <EarnedTitle>[];
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final card = WebSheet(
      semanticLabel: me.shareName,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.night,
                borderRadius: BorderRadius.circular(WebRadius.sheet),
              ),
              child: DizzyView(
                expression: DizzyExpression.calm,
                accessories: {for (final item in worn) ?webAccessory(item)},
                size: 190,
              ),
            ),
            const SizedBox(height: 14),
            Text(me.shareName, style: WebType.display(26, color: p.ink)),
            Text('@${me.username}', style: soft),
          ],
        ),
      ),
    );

    // The groups the student is in, then titles kept from groups they have left.
    final sections = <(String, GroupColor, List<EarnedTitle>)>[
      for (final group in groups)
        (group.name, group.color, [...all.where((t) => t.groupId == group.id)]),
      for (final title in all)
        if (!groups.any((g) => g.id == title.groupId)) (title.groupName, GroupColor.blue, [title]),
    ];

    Future<void> wear(EarnedTitle title, bool value) async {
      final service = ref.read(groupsServiceProvider);
      final uid = ref.read(myUidProvider);
      if (service == null || uid == null) return;
      await webGroupRun(
        ref,
        () => service.wear(uid, title, value, all),
        after: () => ref.invalidate(myTitlesProvider),
      );
    }

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebGroups.groupsAndTitles, style: WebType.display(24, color: p.ink)),
        Text(WebGroups.onlyYou, style: soft),
        const SizedBox(height: 12),
        if (titles.hasError) ...[
          Text(webFriendsError(titles.error!), style: soft),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () => ref.invalidate(myTitlesProvider),
          ),
        ],
        if (sections.isEmpty) ...[
          Text(WebGroups.none, style: soft),
          const SizedBox(height: 10),
          WebButton(label: WebGroups.openGroups, onPressed: () => context.go(WebRoutes.groups)),
        ],
        for (final (name, color, earned) in sections)
          Padding(
            padding: const EdgeInsets.only(bottom: WebSpacing.gap),
            child: WebSheet(
              semanticLabel: name,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        WebGroupBadge(name: name, color: color, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(name, style: WebType.display(20, color: p.ink)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (earned.isEmpty) Text(WebGroups.noTitles, style: soft),
                    for (final title in earned) ...[
                      Divider(color: p.rule),
                      _TitleRow(
                        title: title,
                        stacked: MediaQuery.sizeOf(context).width < 600,
                        onWear: () => wear(title, !title.worn),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    return WebPage(
      title: WebGroups.profileTitle,
      action: settings,
      children: [
        WebStatus(notice, isError: false),
        if (narrow)
          Column(
            children: [
              card,
              const SizedBox(height: WebSpacing.gap),
              list,
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 380, child: card),
              const SizedBox(width: 22),
              Expanded(child: list),
            ],
          ),
      ],
    );
  }
}

/// One earned title with its button; in a very narrow window the button goes underneath.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.title, required this.stacked, required this.onWear});

  final EarnedTitle title;
  final bool stacked;
  final VoidCallback onWear;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final item = webItemName(title.itemId);
    final label = title.worn ? WebGroups.takeOff(item) : WebGroups.wear(item);
    final about = Row(
      children: [
        WebItemPicture(itemId: title.itemId, size: 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.title,
                style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
              ),
              Text(WebGroups.itemLine(item), style: soft),
              Text(title.worn ? WebGroups.wearing : WebGroups.notWearing, style: soft),
            ],
          ),
        ),
      ],
    );
    // One button that changes its words, so the keyboard stays on it.
    final button = WebButton(
      key: ValueKey(title.id),
      label: label,
      semanticLabel: '$label: ${title.title}',
      kind: WebButtonKind.outline,
      onPressed: onWear,
    );
    return stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [about, const SizedBox(height: 8), button],
          )
        : Row(
            children: [
              Expanded(child: about),
              button,
            ],
          );
  }
}
