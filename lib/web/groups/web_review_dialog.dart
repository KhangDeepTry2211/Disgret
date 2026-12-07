// 6.4 Reviewing a claim (spec 038 T113, board WebReview): the redacted photo beside the typed
// grades; approving needs the tick that they match, rejecting needs a reason. Only an admin who is
// not the claimant reaches this, and the server rules check it again. The photo is deleted by the
// same step that decides.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/groups.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../friends/web_friend_dialogs.dart';
import '../friends/web_friend_parts.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import 'web_group_parts.dart';

final _proofProvider = FutureProvider.autoDispose.family<Uint8List?, (String, String)>(
  (ref, id) async => ref.watch(groupsServiceProvider)?.store.proof(id.$1, id.$2),
  retry: (_, _) => null,
);

Future<void> showWebReview(
  BuildContext context, {
  required StudyGroup group,
  required Claim claim,
  required Achievement achievement,
}) => showDialog<void>(
  context: context,
  builder: (context) => _ReviewDialog(group: group, claim: claim, achievement: achievement),
);

class _ReviewDialog extends ConsumerStatefulWidget {
  const _ReviewDialog({required this.group, required this.claim, required this.achievement});

  final StudyGroup group;
  final Claim claim;
  final Achievement achievement;

  @override
  ConsumerState<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends ConsumerState<_ReviewDialog> {
  bool _matches = false;
  RejectReason? _reason;
  bool _busy = false;

  Future<void> _decide({required bool approve}) async {
    final service = ref.read(groupsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final gid = widget.group.id;
    final done = await webGroupRun(
      ref,
      () => approve
          ? service.approve(widget.group, widget.claim, widget.achievement, me)
          : service.store.reject(gid, widget.claim, _reason!, reviewer: me),
      after: () => ref.invalidate(groupPageProvider(gid)),
      done: approve ? WebGroups.approved : WebGroups.rejectedDone,
    );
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
    final soft = WebType.body(14, color: p.ink2);
    final strong = WebType.body(15, weight: FontWeight.w700, color: p.ink);
    final claim = widget.claim;
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final proof = ref.watch(_proofProvider((widget.group.id, claim.id)));
    final bytes = proof.value;

    final photo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebGroups.proofPhoto, style: strong),
        const SizedBox(height: 8),
        if (bytes != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 460),
            child: InteractiveViewer(
              maxScale: 4,
              child: Image.memory(bytes, semanticLabel: WebGroups.proofPhoto),
            ),
          )
        else if (proof.isLoading)
          Text(WebGroups.loading, style: soft)
        else if (proof.hasError) ...[
          Text(webFriendsError(proof.error!), style: soft),
          const SizedBox(height: 8),
          WebButton(
            label: WebAccount.retry,
            kind: WebButtonKind.outline,
            onPressed: () => ref.invalidate(_proofProvider((widget.group.id, claim.id))),
          ),
        ] else
          Text(WebGroups.proofMissing, style: soft),
      ],
    );

    Widget cell(String text, double width, TextStyle style) => SizedBox(
      width: width,
      child: Text(text, textAlign: TextAlign.end, style: style),
    );
    final table = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            WebAvatar(name: claim.claimantName, uid: claim.claimantUid),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                child: Text(
                  WebGroups.reviewTitle(claim.claimantName),
                  style: WebType.display(22, color: p.ink),
                ),
              ),
            ),
            IconButton(
              tooltip: WebMoments.options(claim.claimantName),
              icon: const Icon(Icons.more_horiz_rounded),
              onPressed: () => showWebPersonActions(
                context,
                ref,
                uid: claim.claimantUid,
                name: claim.claimantName,
              ),
            ),
          ],
        ),
        Text('${widget.achievement.title} · ${webRuleText(widget.achievement)}', style: soft),
        const SizedBox(height: 14),
        Text(WebGroups.entered(claim.claimantName), style: strong),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: Text(WebGroups.subject, style: soft)),
            cell(WebGroups.credits, 70, soft),
            cell(WebGroups.grade, 60, soft),
          ],
        ),
        for (final entry in claim.entries) ...[
          Divider(color: p.rule, height: 16),
          Row(
            children: [
              Expanded(
                child: Text(entry.subject, style: WebType.body(14, color: p.ink)),
              ),
              cell('${entry.credits}', 70, soft),
              cell(webGrade(entry.grade), 60, strong),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: p.blueTint,
            borderRadius: BorderRadius.circular(WebRadius.row),
          ),
          child: Row(
            children: [
              Expanded(child: Text(WebGroups.average, style: soft)),
              Text(webGrade(claim.computedAvg), style: strong),
            ],
          ),
        ),
        const SizedBox(height: 10),
        WebSwitchRow(
          label: WebGroups.matches,
          help: WebGroups.visualMatch,
          value: _matches,
          onChanged: (value) => setState(() => _matches = value),
        ),
        Divider(color: p.rule),
        Text(WebGroups.ifReject, style: strong),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final reason in [
              RejectReason.unclear,
              RejectReason.mismatch,
              RejectReason.missingSubject,
              RejectReason.uncovered,
            ])
              WebPill(
                label: WebGroups.reasons[reason.wire]!,
                selected: _reason == reason,
                onTap: () => setState(() => _reason = _reason == reason ? null : reason),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            WebButton(
              label: WebGroups.approve,
              icon: Icons.check_rounded,
              onPressed: _matches && bytes != null && !_busy ? () => _decide(approve: true) : null,
            ),
            WebButton(
              label: WebGroups.reject,
              kind: WebButtonKind.outline,
              onPressed: _reason != null && !_busy ? () => _decide(approve: false) : null,
            ),
            WebButton(
              label: WebMoments.close,
              kind: WebButtonKind.link,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(WebGroups.deletedAfter, style: WebType.body(13, color: p.ink2)),
      ],
    );

    return Dialog(
      backgroundColor: p.sheet,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: narrow
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [photo, const SizedBox(height: 20), table],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: photo),
                    const SizedBox(width: 24),
                    Expanded(flex: 3, child: table),
                  ],
                ),
        ),
      ),
    );
  }
}
