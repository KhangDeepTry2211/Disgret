// 6.4 What only a group's admins can do (spec 038 T110): invite (by username, or the link), name
// admins, set up or take down achievements. Everybody can leave.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../data/group_rules.dart';
import '../../data/models/groups.dart';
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
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import 'web_achievement_editor.dart';
import 'web_group_parts.dart';

Future<void> showWebInvite(BuildContext context, GroupPage page) => showDialog<void>(
  context: context,
  builder: (context) => _InviteDialog(page: page),
);

class _InviteDialog extends ConsumerStatefulWidget {
  const _InviteDialog({required this.page});

  final GroupPage page;

  @override
  ConsumerState<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends ConsumerState<_InviteDialog> {
  final TextEditingController _username = TextEditingController();
  String? _message;
  bool _failed = false;

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  void _say(String message, {bool failed = false}) => setState(() {
    _message = message;
    _failed = failed;
  });

  Future<void> _send() async {
    final service = ref.read(groupsServiceProvider);
    final friends = ref.read(friendsStoreProvider);
    final name = FriendsRules.normalizeUsername(_username.text);
    if (service == null || friends == null || name.isEmpty) return;
    try {
      final uid = await friends.uidForUsername(name);
      if (uid == null) return _say(WebGroups.inviteNotFound, failed: true);
      await service.store.invite(
        GroupInvite(
          groupId: widget.page.group.id,
          uid: uid,
          groupName: widget.page.group.name,
          createdAt: ref.read(clockProvider)(),
        ),
      );
      if (mounted) _say(WebGroups.inviteSent);
    } on Exception {
      if (mounted) _say(WebGroups.inviteRefused, failed: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final group = widget.page.group;
    final code = widget.page.code;
    final link = code == null
        ? null
        : '${Uri.base.origin}/#${WebRoutes.join}/${GroupRules.linkToken(group.id, code)}';
    return WebDialog(
      title: WebGroups.inviteTitle,
      actions: [WebButton(label: WebMoments.close, onPressed: () => Navigator.pop(context))],
      children: [
        WebField(
          controller: _username,
          autofocus: true,
          label: WebGroups.inviteField,
          onSubmitted: _send,
        ),
        const SizedBox(height: 8),
        WebButton(label: WebGroups.inviteSend, kind: WebButtonKind.outline, onPressed: _send),
        WebStatus(_message, isError: _failed),
        if (group.joinMode == JoinMode.link && link != null) ...[
          const SizedBox(height: 16),
          Text(WebGroups.linkIs, style: WebType.body(14, color: p.ink2)),
          SelectableText(link, style: WebType.body(13, color: p.ink)),
          WebButton(
            label: WebGroups.copyLink,
            kind: WebButtonKind.link,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: link));
              _say(WebGroups.copied);
            },
          ),
        ],
      ],
    );
  }
}

Future<void> showWebMembers(BuildContext context, String gid) => showDialog<void>(
  context: context,
  builder: (context) => _MembersDialog(gid: gid),
);

class _MembersDialog extends ConsumerWidget {
  const _MembersDialog({required this.gid});

  final String gid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dialog = context;
    final p = WebPalette.of(context);
    final soft = WebType.body(13, color: p.ink2);
    final page = ref.watch(groupPageProvider(gid)).value;
    final service = ref.watch(groupsServiceProvider);
    void reload() => ref.invalidate(groupPageProvider(gid));
    return WebDialog(
      title: WebGroups.manage,
      actions: [WebButton(label: WebMoments.close, onPressed: () => Navigator.pop(context))],
      children: [
        if (page == null || service == null)
          Text(WebGroups.loading, style: soft)
        else
          for (final member in page.members)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Builder(
                builder: (row) {
                  final change = !page.group.isAdmin(member.uid)
                      ? WebButton(
                          label: WebGroups.makeAdmin,
                          kind: WebButtonKind.link,
                          onPressed: page.group.adminUids.length >= GroupRules.maxAdmins
                              ? null
                              : () => webGroupRun(
                                  ref,
                                  () => service.store.addAdmin(gid, member.uid),
                                  after: reload,
                                ),
                        )
                      : member.uid == page.me && page.group.adminUids.length > 1
                      ? WebButton(
                          label: WebGroups.stepDown,
                          kind: WebButtonKind.link,
                          onPressed: () => webGroupRun(
                            ref,
                            () => service.store.stepDown(gid, member.uid),
                            after: () {
                              reload();
                              Navigator.of(dialog).pop();
                            },
                          ),
                        )
                      : null;
                  // On a narrow window the button goes under the name, which keeps its room.
                  final narrow = MediaQuery.sizeOf(row).width < 560;
                  return Row(
                    children: [
                      WebAvatar(name: member.name, uid: member.uid, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(member.name, style: WebType.body(15, color: p.ink)),
                            if (page.group.isAdmin(member.uid)) Text(WebGroups.admin, style: soft),
                            if (narrow) ?change,
                          ],
                        ),
                      ),
                      if (!narrow) ?change,
                      if (member.uid != page.me)
                        IconButton(
                          tooltip: WebMoments.options(member.name),
                          icon: const Icon(Icons.more_horiz_rounded),
                          onPressed: () => showWebPersonActions(
                            context,
                            ref,
                            uid: member.uid,
                            name: member.name,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        if (page != null && page.group.adminUids.length >= GroupRules.maxAdmins)
          Text(WebGroups.full, style: soft),
      ],
    );
  }
}

/// Adds an achievement, or edits [existing].
Future<void> showWebAchievement(BuildContext context, String gid, {Achievement? existing}) =>
    showDialog<void>(
      context: context,
      builder: (context) => _AchievementDialog(gid: gid, existing: existing),
    );

class _AchievementDialog extends ConsumerStatefulWidget {
  const _AchievementDialog({required this.gid, this.existing});

  final String gid;
  final Achievement? existing;

  @override
  ConsumerState<_AchievementDialog> createState() => _AchievementDialogState();
}

class _AchievementDialogState extends ConsumerState<_AchievementDialog> {
  late final AchievementDraft _draft = AchievementDraft(from: widget.existing);
  String? _error;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final service = ref.read(groupsServiceProvider);
    if (service == null) return;
    if (!_draft.isValid) {
      setState(() => _error = WebGroups.badAchievement);
      return;
    }
    final old = widget.existing;
    final made = service.newAchievement(
      title: _draft.title.text,
      type: _draft.type,
      threshold: _draft.threshold,
      grade: _draft.minGrade,
      itemId: _draft.itemId,
    );
    final navigator = Navigator.of(context);
    final done = await webGroupRun(
      ref,
      () => service.store.saveAchievement(
        widget.gid,
        old == null
            ? made
            : Achievement(
                id: old.id,
                title: made.title,
                type: made.type,
                threshold: made.threshold,
                grade: made.grade,
                itemId: made.itemId,
                createdAt: old.createdAt,
              ),
      ),
      after: () => ref.invalidate(groupPageProvider(widget.gid)),
    );
    if (done) navigator.pop();
  }

  @override
  Widget build(BuildContext context) => WebDialog(
    title: WebGroups.addAchievementTitle,
    actions: [
      WebButton(
        label: WebAccount.cancel,
        kind: WebButtonKind.outline,
        onPressed: () => Navigator.pop(context),
      ),
      WebButton(label: WebGroups.save, onPressed: _save),
    ],
    children: [
      WebAchievementEditor(draft: _draft, onChanged: () => setState(() => _error = null)),
      WebStatus(_error),
    ],
  );
}

Future<bool> webConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => WebDialog(
      title: title,
      actions: [
        WebButton(
          label: WebAccount.cancel,
          kind: WebButtonKind.outline,
          onPressed: () => Navigator.pop(context, false),
        ),
        WebButton(label: confirm, onPressed: () => Navigator.pop(context, true)),
      ],
      children: [Text(message, style: WebType.body(15, color: WebPalette.of(context).ink2))],
    ),
  );
  return sure ?? false;
}

Future<void> webLeaveGroup(BuildContext context, WidgetRef ref, GroupPage page) async {
  final service = ref.read(groupsServiceProvider);
  if (service == null) return;
  final sure = await webConfirm(
    context,
    title: WebGroups.leave,
    message: page.group.memberCount <= 1 ? WebGroups.closeBody : WebGroups.leaveBody,
    confirm: WebGroups.leave,
  );
  if (!sure || !context.mounted) return;
  final router = GoRouter.of(context);
  final notice = ref.read(webFriendsNoticeProvider.notifier);
  var result = LeaveResult.left;
  final done = await webGroupRun(
    ref,
    () async => result = await service.leave(page.group.id, page.me),
    after: () => ref.invalidate(myGroupsProvider),
  );
  if (!done) return;
  if (result == LeaveResult.needsAnotherAdmin) {
    notice.show(WebGroups.needAnotherAdmin);
  } else {
    router.go(WebRoutes.groups);
  }
}
