// 6.4 Report and block (spec 034 US6; constitution I: wherever another person's content appears).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../app_dialogs.dart';
import '../ui/ui.dart';

String reportReasonText(ReportReason reason) => switch (reason) {
  ReportReason.badPhoto => AppStrings.reportBadPhoto,
  ReportReason.bullying => AppStrings.reportBullying,
  ReportReason.privateInfo => AppStrings.reportPrivate,
  ReportReason.other => AppStrings.reportOther,
};

/// Runs a friends action, reloads on success and says when it did not work. True on success.
Future<bool> runFriendsAction(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(FriendsService service, String me) action,
) async {
  final service = ref.read(friendsServiceProvider);
  final me = ref.read(myUidProvider);
  if (service == null || me == null) return false;
  final actions = ref.read(friendsActionsProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action(service, me);
    actions.refresh();
    return true;
  } on Exception {
    messenger.showSnackBar(const SnackBar(content: Text(AppStrings.friendsFailed)));
    return false;
  }
}

Future<void> confirmBlock(BuildContext context, WidgetRef ref, String uid, String name) async {
  final sure = await showConfirmDialog(
    context,
    title: AppStrings.blockTitle(name),
    message: AppStrings.blockMessage,
    confirmLabel: AppStrings.block,
  );
  if (!sure || !context.mounted) return;
  await runFriendsAction(context, ref, (service, me) => service.block(me, uid, name: name));
}

/// Asks why, saves the report (which hides the content at once) and blocks if chosen.
Future<void> showReportSheet(
  BuildContext context, {
  required String target,
  required String name,
  String? photoId,
}) => showAppBottomSheet<void>(
  context,
  builder: (_) => _ReportSheet(target: target, name: name, photoId: photoId),
);

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.target, required this.name, this.photoId});

  final String target;
  final String name;
  final String? photoId;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  ReportReason _reason = ReportReason.badPhoto;
  bool _block = false;
  bool _busy = false;

  Future<void> _send() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = await runFriendsAction(context, ref, (service, me) async {
      await service.report(me, target: widget.target, photoId: widget.photoId, reason: _reason);
      if (_block) await service.block(me, widget.target, name: widget.name);
    });
    if (!mounted) return;
    if (done) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text(AppStrings.reportDone)));
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppStrings.reportTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        FriendsHint(
          widget.photoId == null ? AppStrings.reportPersonHint : AppStrings.reportPhotoHint,
        ),
        for (final reason in ReportReason.values)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: reason == _reason,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                reason == _reason ? AppIcons.check : AppIcons.unchecked,
                color: theme.colorScheme.secondary,
              ),
              title: Text(reportReasonText(reason)),
              onTap: () => setState(() => _reason = reason),
            ),
          ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _block,
          title: const Text(AppStrings.reportAlsoBlock),
          onChanged: (value) => setState(() => _block = value ?? false),
        ),
        const SizedBox(height: AppSpacing.sm),
        GradientPillButton(
          label: AppStrings.reportSend,
          height: AppButton.compact,
          onPressed: _busy ? null : _send,
        ),
      ],
    );
  }
}

/// A small grey line under a title.
class FriendsHint extends StatelessWidget {
  const FriendsHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

/// The "more" button next to another person: report, block and, for a friend, unfriend.
class PersonMenu extends ConsumerWidget {
  const PersonMenu({
    required this.uid,
    required this.name,
    this.photoId,
    this.canRemove = false,
    super.key,
  });

  final String uid;
  final String name;

  /// Set when the report is about one photo.
  final String? photoId;
  final bool canRemove;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final sure = await showConfirmDialog(
      context,
      title: AppStrings.removeFriend,
      message: AppStrings.removeFriendMessage(name),
      confirmLabel: AppStrings.removeFriend,
    );
    if (!sure || !context.mounted) return;
    await runFriendsAction(context, ref, (service, me) => service.remove(me, uid));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: photoId == null ? AppStrings.personOptions(name) : AppStrings.photoOptions,
      icon: const Icon(AppIcons.more),
      onSelected: (choice) {
        switch (choice) {
          case 'report':
            showReportSheet(context, target: uid, name: name, photoId: photoId);
          case 'block':
            confirmBlock(context, ref, uid, name);
          case 'remove':
            _remove(context, ref);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'report', child: Text(AppStrings.report)),
        const PopupMenuItem(value: 'block', child: Text(AppStrings.block)),
        if (canRemove) const PopupMenuItem(value: 'remove', child: Text(AppStrings.removeFriend)),
      ],
    );
  }
}
