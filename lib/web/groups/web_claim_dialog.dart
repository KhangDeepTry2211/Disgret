// 6.4 "Gửi minh chứng" (spec 038 T112, board WebProof): type the grades, see the credit-weighted
// average, choose the grade sheet, cover the name and student number, look at the result and send.
// The covered pixels are painted black before the picture leaves the browser; it is at most 300 KB.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/group_rules.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_friend_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../away/tab_presence.dart';
import '../friends/web_friend_parts.dart';
import '../friends/web_picture_progress.dart';
import '../friends/web_pictures.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import 'web_group_parts.dart';
import 'web_proof_preview.dart';
import 'web_redaction.dart';

Future<void> showWebClaim(
  BuildContext context, {
  required StudyGroup group,
  required Achievement achievement,
  required String myName,
  bool coverMore = false,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) =>
      _ClaimDialog(group: group, achievement: achievement, myName: myName, coverMore: coverMore),
);

class _Row {
  final TextEditingController subject = TextEditingController();
  final TextEditingController credits = TextEditingController();
  final TextEditingController grade = TextEditingController();

  bool get isBlank => '${subject.text}${credits.text}${grade.text}'.trim().isEmpty;

  /// Null while it is incomplete or out of range.
  GradeEntry? get entry {
    final c = int.tryParse(credits.text.trim());
    final g = webParseGrade(grade.text);
    if (c == null || g == null) return null;
    final e = GradeEntry(subject: subject.text.trim(), credits: c, grade: g);
    return GroupRules.isValidEntry(e) ? e : null;
  }

  void dispose() {
    subject.dispose();
    credits.dispose();
    grade.dispose();
  }
}

class _ClaimDialog extends ConsumerStatefulWidget {
  const _ClaimDialog({
    required this.group,
    required this.achievement,
    required this.myName,
    required this.coverMore,
  });

  final StudyGroup group;
  final Achievement achievement;
  final String myName;

  /// The last photo was refused for showing too much.
  final bool coverMore;

  @override
  ConsumerState<_ClaimDialog> createState() => _ClaimDialogState();
}

class _ClaimDialogState extends ConsumerState<_ClaimDialog> {
  final List<_Row> _rows = [_Row()];
  Uint8List? _picture;
  List<Rect> _boxes = const [];
  PictureStage? _progress;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  List<GradeEntry> get _entries => [for (final row in _rows) ?row.entry];

  bool get _entriesComplete => _rows.every((r) => r.isBlank || r.entry != null);

  Future<void> _pick() async {
    ref.read(webBlurHoldProvider).untilFocus();
    final result = await ref
        .read(webPicturesProvider)
        .pick(
          PictureLimits.proof,
          onStage: (stage) {
            if (mounted) setState(() => _progress = stage);
          },
        );
    if (!mounted) return;
    setState(() {
      _progress = null;
      if (result == null) return;
      final jpeg = result.jpeg;
      _picture = jpeg;
      _boxes = jpeg == null ? const [] : const [webHeaderCover];
      _error = jpeg == null ? webPictureProblem(result.problem!) : null;
    });
  }

  Future<void> _send() async {
    final service = ref.read(groupsServiceProvider);
    final me = ref.read(myUidProvider);
    final picture = _picture;
    if (_busy || service == null || me == null || picture == null) return;
    final notice = ref.read(webFriendsNoticeProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final boxes = _boxes;
      final redacted = await ref
          .read(webPicturesProvider)
          .redact(picture, boxes, PictureLimits.proof);
      final jpeg = redacted.jpeg;
      if (jpeg == null) {
        error = webPictureProblem(redacted.problem!);
      } else if (!mounted || !await showWebProofPreview(context, jpeg, boxes)) {
        // Back to the covering step; nothing has left the browser.
        if (mounted) setState(() => _busy = false);
        return;
      } else if (!await service.submit(
        group: widget.group,
        achievement: widget.achievement,
        me: me,
        myName: widget.myName,
        entries: _entries,
        proof: jpeg,
      )) {
        error = WebGroups.failed;
      }
    } on Exception catch (e) {
      debugPrint('Claim not sent: $e');
      error = WebGroups.failed;
    }
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    notice.show(WebGroups.sent);
    ref.invalidate(groupPageProvider(widget.group.id));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final grades = _grades(p);
    final photo = _photo(p);
    return Dialog(
      backgroundColor: p.sheet,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(WebGroups.claimTitle, style: WebType.display(24, color: p.ink)),
                    ),
                  ),
                  WebButton(
                    label: WebMoments.close,
                    kind: WebButtonKind.outline,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Text(
                WebGroups.claimFor(widget.achievement.title, widget.group.name),
                style: WebType.body(15, color: p.ink2),
              ),
              Text(webRuleText(widget.achievement), style: WebType.body(14, color: p.ink2)),
              const SizedBox(height: 16),
              if (narrow) ...[
                grades,
                const SizedBox(height: 20),
                photo,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: grades),
                    const SizedBox(width: 24),
                    Expanded(child: photo),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grades(WebPalette p) {
    final soft = WebType.body(14, color: p.ink2);
    final strong = WebType.body(15, weight: FontWeight.w700, color: p.ink);
    final entries = _entries;
    final average = GroupRules.weightedAverage(entries);
    final achievement = widget.achievement;
    InputDecoration field(String label) =>
        InputDecoration(labelText: label, isDense: true, counterText: '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebGroups.step1, style: strong),
        const SizedBox(height: 10),
        for (final (i, row) in _rows.indexed)
          Padding(
            key: ObjectKey(row),
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (context) {
                final subject = TextField(
                  controller: row.subject,
                  autofocus: i == 0,
                  maxLength: GroupRules.subjectMax,
                  onChanged: (_) => setState(() {}),
                  decoration: field(WebGroups.subject),
                );
                // On a narrow window the subject takes a line of its own: its name must be readable.
                final narrow = MediaQuery.sizeOf(context).width < 560;
                final numbers = Row(
                  children: [
                    if (!narrow) ...[Expanded(child: subject), const SizedBox(width: 8)],
                    SizedBox(
                      width: 86,
                      child: TextField(
                        controller: row.credits,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: field(WebGroups.credits),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: row.grade,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: field(WebGroups.grade),
                      ),
                    ),
                    IconButton(
                      tooltip: WebGroups.removeSubject(i + 1),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _rows.length == 1
                          ? null
                          : () => setState(() {
                              _rows.remove(row);
                              WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
                            }),
                    ),
                  ],
                );
                if (!narrow) return numbers;
                return Column(children: [subject, const SizedBox(height: 8), numbers]);
              },
            ),
          ),
        if (_rows.length < GroupRules.maxEntries)
          WebButton(
            label: WebGroups.addSubject,
            kind: WebButtonKind.outline,
            icon: Icons.add_rounded,
            onPressed: () => setState(() => _rows.add(_Row())),
          ),
        if (!_entriesComplete) WebStatus(WebGroups.badEntry, isError: false),
        const SizedBox(height: 12),
        if (average != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.blueTint,
              borderRadius: BorderRadius.circular(WebRadius.row),
            ),
            child: Row(
              children: [
                Expanded(child: Text(WebGroups.average, style: soft)),
                Text(webGrade(average), style: strong),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(WebGroups.unverified(webGrade(average)), style: soft),
          Semantics(
            liveRegion: true,
            child: Text(
              GroupRules.meets(achievement, entries)
                  ? WebGroups.meets
                  : achievement.type == AchievementType.countGte
                  ? WebGroups.countedSoFar(
                      GroupRules.counted(achievement, entries),
                      webGrade(achievement.threshold),
                    )
                  : WebGroups.notYet,
              style: strong,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(WebGroups.visualMatch, style: soft),
      ],
    );
  }

  Widget _photo(WebPalette p) {
    final soft = WebType.body(13, color: p.ink2);
    final picture = _picture;
    final size = picture == null ? null : jpegSize(picture);
    final progress = _progress;
    final ready =
        picture != null &&
        _boxes.isNotEmpty &&
        _entriesComplete &&
        GroupRules.meets(widget.achievement, _entries);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          WebGroups.step2,
          style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
        ),
        const SizedBox(height: 10),
        if (widget.coverMore) WebStatus(WebGroups.coverMore),
        if (progress != null)
          Center(child: WebPictureProgress(stage: progress))
        else if (picture != null && size != null) ...[
          WebRedaction(
            picture: picture,
            size: size,
            boxes: _boxes,
            onChanged: (boxes) => setState(() => _boxes = boxes),
          ),
        ],
        const SizedBox(height: 8),
        WebButton(
          label: picture == null ? WebGroups.choosePhoto : WebGroups.otherPhoto,
          kind: WebButtonKind.outline,
          icon: Icons.image_outlined,
          onPressed: progress != null || _busy ? null : _pick,
        ),
        const SizedBox(height: 10),
        Text(WebGroups.whoSees('${GroupRules.proofLife.inDays}'), style: soft),
        WebStatus(_error),
        const SizedBox(height: 12),
        WebButton(
          label: _busy ? WebGroups.preparing : WebGroups.checkPhoto,
          kind: WebButtonKind.accent,
          icon: Icons.visibility_outlined,
          onPressed: ready && !_busy ? () => unawaited(_send()) : null,
        ),
      ],
    );
  }
}
