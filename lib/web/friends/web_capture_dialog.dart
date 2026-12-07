// 6.4 "Chụp một khoảnh khắc" (spec 038 FR-041, FR-042, board WebSnap): the computer's camera or a
// file, then who gets it. The label is made from a saved record and cannot be typed (a session of
// 5 minutes or more finished in the last hour, or a milestone reached today), as on the phone. The
// picture is re-encoded without EXIF and at most 200 KB before it is sent (PhotoPrep).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_friend_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/term_providers.dart' show allSessionsProvider, milestonesProvider;
import '../../services/friends_service.dart';
import '../../theme/web_theme.dart';
import '../../widgets/friends/friend_widgets.dart' show labelText;
import '../away/tab_presence.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_pressable.dart';
import 'web_camera.dart';
import 'web_friend_parts.dart';
import 'web_picture_progress.dart';
import 'web_pictures.dart';

Future<void> showWebCapture(BuildContext context) =>
    showDialog<void>(context: context, builder: (context) => const _CaptureDialog());

class _CaptureDialog extends ConsumerStatefulWidget {
  const _CaptureDialog();

  @override
  ConsumerState<_CaptureDialog> createState() => _CaptureDialogState();
}

class _CaptureDialogState extends ConsumerState<_CaptureDialog> {
  final TextEditingController _caption = TextEditingController();
  final Set<String> _leftOut = {};
  WebCamera? _camera;
  bool _opening = false;

  /// The camera could not be used: choosing a file becomes the main button.
  bool _noCamera = false;

  /// Set while a chosen or taken picture is being prepared.
  PictureStage? _progress;
  Uint8List? _picture;
  int _label = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _camera?.close();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _openCamera() async {
    final camera = ref.read(webCameraProvider)();
    setState(() {
      _opening = true;
      _error = null;
    });
    // The browser's question takes the focus; that is not the student leaving.
    final start = await ref.read(webBlurHoldProvider).during(camera.open);
    if (!mounted) {
      camera.close();
      return;
    }
    setState(() {
      _opening = false;
      _camera = start == CameraStart.ok ? camera : null;
      _noCamera = start != CameraStart.ok;
      _error = switch (start) {
        CameraStart.ok => null,
        CameraStart.denied => WebMoments.cameraDenied,
        CameraStart.missing => WebMoments.cameraMissing,
        CameraStart.failed => WebMoments.cameraFailed,
      };
    });
  }

  void _show(PictureResult result) {
    final jpeg = result.jpeg;
    setState(() {
      _progress = null;
      _picture = jpeg;
      _error = jpeg == null ? webPictureProblem(result.problem!) : null;
    });
  }

  void _onStage(PictureStage stage) {
    if (mounted) setState(() => _progress = stage);
  }

  Future<void> _shoot() async {
    final frame = await _camera?.capture();
    if (!mounted) return;
    if (frame == null) {
      setState(() => _error = WebMoments.cameraFailed);
      return;
    }
    _camera?.close();
    setState(() => _camera = null);
    _onStage(PictureStage.reading);
    final result = await ref
        .read(webPicturesProvider)
        .prepare(frame, PictureLimits.moment, onStage: _onStage);
    if (mounted) _show(result);
  }

  Future<void> _pick() async {
    // The file window blurs the page until it closes, chosen or not.
    ref.read(webBlurHoldProvider).untilFocus();
    try {
      final result = await ref
          .read(webPicturesProvider)
          .pick(PictureLimits.moment, onStage: _onStage);
      if (!mounted || result == null) return;
      _camera?.close();
      _camera = null;
      _show(result);
    } on Object catch (error) {
      debugPrint('Picture failed: $error');
      if (mounted) _show(const PictureResult.refused(PictureProblem.unreadable));
    }
  }

  Future<void> _send(LabelOption option, List<String> recipients) async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    final picture = _picture;
    if (_busy || service == null || me == null || picture == null) return;
    final actions = ref.read(friendsActionsProvider);
    final notice = ref.read(webFriendsNoticeProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await service.send(
        me: me,
        picture: picture,
        label: option.label,
        recipients: recipients,
        caption: _caption.text,
      );
    } on SendRefused catch (refused) {
      error = switch (refused.problem) {
        SendProblem.dailyLimit => AppStrings.postDailyLimit,
        SendProblem.noRecipient => AppStrings.postNeedRecipient,
        SendProblem.noLabel => AppStrings.postNoLabel,
        SendProblem.captionTooLong || null => AppStrings.postBadPicture,
      };
    } on Exception {
      error = AppStrings.postFailed;
    }
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    notice.show(AppStrings.postSent);
    actions.refresh();
    ref.invalidate(myPhotosProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final people = ref.watch(friendsOverviewProvider).value;
    final friends = people?.friends ?? const <String>[];
    final options = FriendsRules.labelOptions(
      sessions: ref.watch(allSessionsProvider),
      milestones: ref.watch(milestonesProvider),
      now: ref.watch(clockProvider)(),
    );
    final blocked = friends.isEmpty
        ? AppStrings.postNeedFriends
        : options.isEmpty
        ? AppStrings.postNoLabel
        : null;
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final Widget body;
    if (blocked != null) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(blocked, style: WebType.body(15, color: p.ink2))],
      );
    } else {
      final picture = _picture;
      final stage = _stage(p, picture);
      final form = _form(p, soft, people!, options);
      body = narrow
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [stage, const SizedBox(height: 16), form],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stage),
                const SizedBox(width: 24),
                Expanded(child: form),
              ],
            );
    }

    return Dialog(
      backgroundColor: p.sheet,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: blocked != null ? 460 : 920),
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
                      child: Text(
                        blocked != null && options.isEmpty && friends.isNotEmpty
                            ? AppStrings.postNoLabelTitle
                            : WebMoments.captureTitle,
                        style: WebType.display(24, color: p.ink),
                      ),
                    ),
                  ),
                  WebButton(
                    label: WebMoments.close,
                    kind: WebButtonKind.outline,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(WebMoments.captureLead, style: soft),
              const SizedBox(height: 16),
              body,
            ],
          ),
        ),
      ),
    );
  }

  Widget _stage(WebPalette p, Uint8List? picture) {
    final camera = _camera;
    final preparing = _progress;
    final Widget inside;
    if (preparing != null) {
      inside = Center(
        child: WebPictureProgress(stage: preparing, color: p.onNight),
      );
    } else if (picture != null) {
      inside = Image.memory(picture, fit: BoxFit.contain, semanticLabel: AppStrings.postPreview);
    } else if (camera != null) {
      inside = camera.preview();
    } else {
      inside = Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            _opening ? WebMoments.cameraStarting : WebMoments.captureLead,
            textAlign: TextAlign.center,
            style: WebType.body(15, color: p.onNight),
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(WebRadius.row),
            child: ColoredBox(color: p.night, child: inside),
          ),
        ),
        // The line about the camera or the file sits by the buttons it is about.
        if (picture == null) WebStatus(_error),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            if (picture == null && camera != null)
              WebButton(label: WebMoments.shutter, icon: Icons.circle_outlined, onPressed: _shoot),
            if (picture == null && camera == null)
              WebButton(
                label: WebMoments.openCamera,
                kind: _noCamera ? WebButtonKind.outline : WebButtonKind.primary,
                icon: Icons.photo_camera_outlined,
                onPressed: _opening || preparing != null ? null : _openCamera,
              ),
            if (picture == null)
              WebButton(
                label: WebMoments.pickFile,
                kind: _noCamera ? WebButtonKind.primary : WebButtonKind.outline,
                icon: Icons.image_outlined,
                onPressed: preparing != null ? null : _pick,
              )
            else
              WebButton(
                label: WebMoments.retake,
                kind: WebButtonKind.outline,
                onPressed: _busy ? null : () => setState(() => _picture = null),
              ),
          ],
        ),
      ],
    );
  }

  Widget _form(WebPalette p, TextStyle soft, FriendsOverview people, List<LabelOption> options) {
    final chosen = options[_label.clamp(0, options.length - 1)];
    final recipients = [
      for (final uid in people.friends)
        if (!_leftOut.contains(uid)) uid,
    ];
    Widget choice(String label, {required bool selected, required VoidCallback onTap}) =>
        WebPressable(
          semanticLabel: label,
          selected: selected,
          onTap: onTap,
          builder: (context, hovered) => Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? p.button : (hovered ? p.blueTint : const Color(0x00000000)),
              borderRadius: BorderRadius.circular(WebRadius.pill),
              border: Border.all(color: selected ? p.button : p.rule, width: 1.4),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: WebType.body(
                  14,
                  weight: FontWeight.w600,
                  color: selected ? p.onButton : p.ink,
                ),
              ),
            ),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebField(controller: _caption, label: WebMoments.captionLabel, maxLength: 80),
        const SizedBox(height: 14),
        Text(
          AppStrings.postTo,
          style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            choice(
              WebMoments.everyone,
              selected: _leftOut.isEmpty,
              onTap: () => setState(() {
                _leftOut.isEmpty ? _leftOut.addAll(people.friends) : _leftOut.clear();
              }),
            ),
            for (final uid in people.friends)
              choice(
                people.nameOf(uid).isEmpty ? AppStrings.unknownPerson : people.nameOf(uid),
                selected: !_leftOut.contains(uid),
                onTap: () => setState(() {
                  if (!_leftOut.remove(uid)) _leftOut.add(uid);
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(WebMoments.labelFrom, style: soft),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < options.length; i++)
              choice(
                labelText(options[i].label),
                selected: options[i] == chosen,
                onTap: () => setState(() => _label = i),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(AppStrings.postDocumentWarning, style: soft),
        const SizedBox(height: 4),
        Text(AppStrings.postFootnote, style: soft),
        if (_picture != null) WebStatus(_error),
        const SizedBox(height: 14),
        WebButton(
          label: _busy ? WebMoments.sending : AppStrings.postSend,
          kind: WebButtonKind.accent,
          icon: Icons.send_rounded,
          onPressed: _busy || _picture == null || recipients.isEmpty
              ? null
              : () => unawaited(_send(chosen, recipients)),
        ),
        if (recipients.isEmpty) Text(AppStrings.postNeedRecipient, style: soft),
      ],
    );
  }
}
