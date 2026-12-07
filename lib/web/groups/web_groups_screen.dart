// 6.4 The groups of a student (spec 038 T110): their groups, invitations, entering by a link, and
// "Tạo nhóm". Also the page an invitation link opens.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/group_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../services/groups_service.dart';
import '../../theme/web_theme.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_group_parts.dart';

/// The "Bạn bè / Nhóm" switch of the boards.
class WebSocialSwitch extends StatelessWidget {
  const WebSocialSwitch({required this.groups, super.key});

  final bool groups;

  @override
  Widget build(BuildContext context) => WebSegmented(
    semanticLabel: WebGroups.title,
    labels: WebGroups.segments,
    selected: groups ? 1 : 0,
    onSelect: (i) => context.go(i == 1 ? WebRoutes.groups : WebRoutes.friends),
  );
}

class WebGroupsScreen extends ConsumerWidget {
  const WebGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WebSharingGate(
    title: WebGroups.title,
    builder: (me) => _Groups(me: me),
  );
}

class _Groups extends ConsumerStatefulWidget {
  const _Groups({required this.me});

  final ShareProfile me;

  @override
  ConsumerState<_Groups> createState() => _GroupsState();
}

class _GroupsState extends ConsumerState<_Groups> {
  final TextEditingController _link = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _reload() {
    ref.invalidate(myGroupsProvider);
    ref.invalidate(groupInvitesProvider);
  }

  void _openLink() {
    final parsed = GroupRules.parseToken(_link.text);
    if (parsed == null) {
      ref.read(webFriendsNoticeProvider.notifier).show(WebGroups.joinRefused);
      return;
    }
    context.go('${WebRoutes.join}/${GroupRules.linkToken(parsed.groupId, parsed.code)}');
  }

  Future<void> _accept(GroupInvite invite) async {
    final service = ref.read(groupsServiceProvider);
    if (service == null) return;
    var result = JoinGroupResult.refused;
    final ok = await webGroupRun(
      ref,
      () async => result = await service.acceptInvite(invite, widget.me.shareName),
      after: _reload,
    );
    if (!ok || !mounted) return;
    if (result == JoinGroupResult.ok) {
      context.go(WebRoutes.group(invite.groupId));
    } else {
      ref.read(webFriendsNoticeProvider.notifier).show(WebGroups.joinRefused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);
    final groups = ref.watch(myGroupsProvider);
    final asked = ref.watch(groupInvitesProvider);
    final invites = asked.value ?? const <GroupInvite>[];
    final me = ref.watch(myUidProvider);
    final notice = ref.watch(webFriendsNoticeProvider);
    return WebPage(
      title: WebGroups.title,
      action: const WebSocialSwitch(groups: true),
      children: [
        Text(WebGroups.intro, style: soft),
        const SizedBox(height: 12),
        WebStatus(notice, isError: false),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The groups below say it themselves when both could not be read.
              if (asked.hasError && !groups.hasError) ...[
                WebStatus(WebGroups.invitesFailed),
                WebButton(label: WebAccount.retry, kind: WebButtonKind.outline, onPressed: _reload),
                const SizedBox(height: WebSpacing.gap),
              ],
              if (invites.isNotEmpty) ...[
                WebSheet(
                  semanticLabel: WebGroups.invites,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(WebGroups.invites, style: WebType.display(22, color: p.ink)),
                      const SizedBox(height: 6),
                      Text(WebGroups.friendsSeeGroups, style: WebType.body(13, color: p.ink2)),
                      for (final invite in invites)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                invite.groupName,
                                style: WebType.body(16, weight: FontWeight.w700, color: p.ink),
                              ),
                              WebButton(
                                label: WebGroups.acceptInvite,
                                onPressed: () => _accept(invite),
                              ),
                              WebButton(
                                label: WebGroups.declineInvite,
                                kind: WebButtonKind.outline,
                                onPressed: me == null
                                    ? null
                                    : () => webGroupRun(
                                        ref,
                                        () => ref
                                            .read(groupsServiceProvider)!
                                            .store
                                            .deleteInvite(invite.groupId, me),
                                        after: _reload,
                                      ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: WebSpacing.gap),
              ],
              WebSheet(
                semanticLabel: WebGroups.mine,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(WebGroups.mine, style: WebType.display(22, color: p.ink)),
                    const SizedBox(height: 12),
                    ...switch (groups) {
                      AsyncData(value: final list) when list.isEmpty => [
                        Text(WebGroups.none, style: soft),
                      ],
                      AsyncData(value: final list) => [for (final group in list) _row(p, group)],
                      AsyncError(error: final error) => [
                        Text(webFriendsError(error), style: soft),
                        WebButton(
                          label: WebAccount.retry,
                          kind: WebButtonKind.outline,
                          onPressed: _reload,
                        ),
                      ],
                      _ => [Text(WebGroups.loading, style: soft)],
                    },
                    const SizedBox(height: 16),
                    WebButton(
                      label: WebGroups.create,
                      icon: Icons.add_rounded,
                      onPressed: () => context.go(WebRoutes.groupNew),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: WebSpacing.gap),
              WebSheet(
                semanticLabel: WebGroups.linkJoin,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebField(controller: _link, label: WebGroups.linkField, onSubmitted: _openLink),
                    const SizedBox(height: 10),
                    WebButton(
                      label: WebGroups.linkJoin,
                      kind: WebButtonKind.outline,
                      onPressed: _openLink,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(WebPalette p, StudyGroup group) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: WebPressable(
      semanticLabel: '${group.name}, ${WebGroups.members(group.memberCount)}',
      radius: WebRadius.row,
      onTap: () => context.go(WebRoutes.group(group.id)),
      builder: (context, hovered) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: hovered ? p.blueTint : const Color(0x00000000),
          borderRadius: BorderRadius.circular(WebRadius.row),
        ),
        child: Row(
          children: [
            WebGroupBadge(name: group.name, color: group.color, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: WebType.body(16, weight: FontWeight.w700, color: p.ink),
                  ),
                  Text(
                    WebGroups.members(group.memberCount),
                    style: WebType.body(13, color: p.ink2),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.ink2),
          ],
        ),
      ),
    ),
  );
}

class WebJoinScreen extends ConsumerStatefulWidget {
  const WebJoinScreen({required this.token, super.key});

  final String token;

  @override
  ConsumerState<WebJoinScreen> createState() => _WebJoinScreenState();
}

class _WebJoinScreenState extends ConsumerState<WebJoinScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _join(ShareProfile me) async {
    final service = ref.read(groupsServiceProvider);
    final uid = ref.read(myUidProvider);
    if (_busy || service == null || uid == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await service.joinByLink(widget.token, uid, me.shareName);
      ref.invalidate(myGroupsProvider);
      if (!mounted) return;
      final gid = GroupRules.parseToken(widget.token)?.groupId;
      if (result != JoinGroupResult.refused && gid != null) {
        context.go(WebRoutes.group(gid));
        return;
      }
      setState(() => _message = WebGroups.joinRefused);
    } on Exception catch (error) {
      if (mounted) setState(() => _message = webFriendsError(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebSharingGate(
      title: WebGroups.joinTitle,
      builder: (me) => WebPage(
        title: WebGroups.joinTitle,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: WebSheet(
              semanticLabel: WebGroups.joinTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(WebGroups.joinBody, style: WebType.body(15, color: p.ink2)),
                  WebStatus(_message),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      WebButton(
                        label: WebGroups.acceptInvite,
                        onPressed: _busy ? null : () => _join(me),
                      ),
                      WebButton(
                        label: WebGroups.openGroups,
                        kind: WebButtonKind.outline,
                        onPressed: () => context.go(WebRoutes.groups),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
