// 6.4 Dialogs of the moments page (spec 038 FR-045, ADR-0019): what can be done about a person,
// reporting (which hides the content at once), blocking, ending a friendship, and an own photo with
// who reacted. Report and block are reachable wherever another person's content appears.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../theme/web_theme.dart';
import '../../widgets/friends/friend_widgets.dart' show labelText;
import '../../widgets/friends/person_menu.dart' show reportReasonText;
import '../data/web_dates.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_pressable.dart';
import 'web_friend_parts.dart';

String webReactionText(ReactionKind kind) => switch (kind) {
  ReactionKind.fire => AppStrings.reactionFire,
  ReactionKind.cheer => AppStrings.reactionCheer,
  ReactionKind.great => AppStrings.reactionGreat,
};

IconData webReactionIcon(ReactionKind kind) => switch (kind) {
  ReactionKind.fire => Icons.local_fire_department_outlined,
  ReactionKind.cheer => Icons.favorite_border_rounded,
  ReactionKind.great => Icons.check_rounded,
};

class WebDialog extends StatelessWidget {
  const WebDialog({required this.title, required this.children, required this.actions, super.key});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      scrollable: true,
      title: Text(title, style: WebType.display(22, color: p.ink)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
      actions: actions,
    );
  }
}

enum _PersonChoice { profile, report, block, remove }

/// The "…" next to another person or their photo.
Future<void> showWebPersonActions(
  BuildContext context,
  WidgetRef ref, {
  required String uid,
  required String name,
  String? photoId,
  bool canRemove = false,
  bool offerProfile = true,
}) async {
  // Only friends have a profile the other can open.
  final isFriend = ref.read(friendsOverviewProvider).value?.friends.contains(uid) ?? false;
  final choice = await showDialog<_PersonChoice>(
    context: context,
    builder: (context) => WebDialog(
      title: name,
      actions: [
        WebButton(
          label: WebMoments.close,
          kind: WebButtonKind.link,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        for (final (value, label) in [
          if (offerProfile && isFriend) (_PersonChoice.profile, WebGroups.viewProfile),
          (_PersonChoice.report, AppStrings.report),
          (_PersonChoice.block, AppStrings.block),
          if (canRemove) (_PersonChoice.remove, AppStrings.removeFriend),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: WebButton(
              label: label,
              kind: WebButtonKind.outline,
              onPressed: () => Navigator.pop(context, value),
            ),
          ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _PersonChoice.profile:
      context.go(WebRoutes.person(uid));
    case _PersonChoice.report:
      await showDialog<void>(
        context: context,
        builder: (context) => _ReportDialog(target: uid, name: name, photoId: photoId),
      );
    case _PersonChoice.block:
      final sure = await _confirm(
        context,
        title: AppStrings.blockTitle(name),
        message: AppStrings.blockMessage,
        confirm: AppStrings.block,
      );
      if (sure) await webFriendsRun(ref, (service, me) => service.block(me, uid, name: name));
    case _PersonChoice.remove:
      final sure = await _confirm(
        context,
        title: AppStrings.removeFriend,
        message: AppStrings.removeFriendMessage(name),
        confirm: AppStrings.removeFriend,
      );
      if (sure) await webFriendsRun(ref, (service, me) => service.remove(me, uid));
  }
}

Future<bool> _confirm(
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
          label: WebMoments.cancel,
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

class _ReportDialog extends ConsumerStatefulWidget {
  const _ReportDialog({required this.target, required this.name, this.photoId});

  final String target;
  final String name;
  final String? photoId;

  @override
  ConsumerState<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<_ReportDialog> {
  ReportReason _reason = ReportReason.badPhoto;
  bool _block = false;
  bool _busy = false;

  Future<void> _send() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final done = await webFriendsRun(ref, (service, me) async {
      await service.report(me, target: widget.target, photoId: widget.photoId, reason: _reason);
      if (_block) await service.block(me, widget.target, name: widget.name);
    }, done: AppStrings.reportDone);
    if (!mounted) return;
    if (done) {
      navigator.pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebDialog(
      title: AppStrings.reportTitle,
      actions: [
        WebButton(
          label: WebMoments.cancel,
          kind: WebButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        WebButton(label: AppStrings.reportSend, onPressed: _busy ? null : _send),
      ],
      children: [
        Text(
          widget.photoId == null ? AppStrings.reportPersonHint : AppStrings.reportPhotoHint,
          style: WebType.body(14, color: p.ink2),
        ),
        const SizedBox(height: 10),
        for (final reason in ReportReason.values)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: reason == _reason,
            child: WebPressable(
              semanticLabel: reportReasonText(reason),
              radius: WebRadius.row,
              selected: reason == _reason,
              onTap: () => setState(() => _reason = reason),
              builder: (context, hovered) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  color: hovered ? p.blueTint : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(WebRadius.row),
                ),
                child: Row(
                  children: [
                    Icon(
                      reason == _reason
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 20,
                      color: reason == _reason ? p.blue : p.ink2,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(reportReasonText(reason), style: WebType.body(15, color: p.ink)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        WebSwitchRow(
          label: AppStrings.reportAlsoBlock,
          value: _block,
          onChanged: (value) => setState(() => _block = value),
        ),
      ],
    );
  }
}

/// An own photo: the picture, who reacted (never a number) and deleting it.
Future<void> showWebOwnPhoto(BuildContext context, FriendPhoto photo, Map<String, String> names) =>
    showDialog<void>(
      context: context,
      builder: (context) => _OwnPhotoDialog(photo: photo, names: names),
    );

class _OwnPhotoDialog extends ConsumerWidget {
  const _OwnPhotoDialog({required this.photo, required this.names});

  final FriendPhoto photo;
  final Map<String, String> names;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await _confirm(
      context,
      title: AppStrings.momentDelete,
      message: AppStrings.momentDeleteMessage,
      confirm: AppStrings.momentDelete,
    );
    if (!sure || !context.mounted) return;
    final navigator = Navigator.of(context);
    final done = await webFriendsRun(ref, (service, me) => service.deleteMyPhoto(me, photo.id));
    if (done) {
      ref.invalidate(myPhotosProvider);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final expired = photo.expiredAt(ref.watch(clockProvider)());
    final reactions = ref.watch(photoReactionsProvider(photo.id));
    final time = WebMoments.postedAt(WebDates.time(photo.createdAt));
    return WebDialog(
      title: WebMoments.mine,
      actions: [
        WebButton(
          label: AppStrings.momentDelete,
          kind: WebButtonKind.link,
          onPressed: () => _delete(context, ref),
        ),
        WebButton(label: WebMoments.close, onPressed: () => Navigator.pop(context)),
      ],
      children: [
        SizedBox(
          height: 300,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(WebRadius.row),
            child: WebMomentImage(photo: photo, label: time, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 10),
        Text('$time · ${labelText(photo.label)}', style: soft),
        if (photo.caption.isNotEmpty) Text(photo.caption, style: WebType.body(15, color: p.ink)),
        if (expired) Text(WebMoments.expired, style: soft),
        const SizedBox(height: 12),
        Text(
          AppStrings.momentReactions,
          style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
        ),
        ...switch (reactions) {
          AsyncData(value: final list) when list.isNotEmpty => [
            for (final reaction in list)
              Text(
                '${names[reaction.viewer] ?? AppStrings.unknownPerson} · '
                '${webReactionText(reaction.kind)}',
                style: soft,
              ),
          ],
          AsyncData() => [Text(AppStrings.momentNoReactions, style: soft)],
          AsyncError() => [Text(AppStrings.momentNoReactions, style: soft)],
          _ => [Text(WebMoments.loading, style: soft)],
        },
      ],
    );
  }
}
