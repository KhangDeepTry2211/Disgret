// 6.4 The last look before a grade sheet leaves the browser (spec 038 FR-053): the covered picture,
// as large as it can be shown or at its real size, and one confirmation for every covered area.
// The bytes shown here are the bytes that are sent.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/web_group_strings.dart';
import '../../theme/web_theme.dart';
import '../friends/web_pictures.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import 'web_redaction.dart';

/// True when the claimant confirmed every area and asked to send.
Future<bool> showWebProofPreview(BuildContext context, Uint8List jpeg, List<Rect> boxes) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _Preview(jpeg: jpeg, boxes: boxes),
    ) ??
    false;

class _Preview extends StatefulWidget {
  const _Preview({required this.jpeg, required this.boxes});

  final Uint8List jpeg;
  final List<Rect> boxes;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late final List<bool> _areas = List.filled(widget.boxes.length, false);
  bool _identity = false;
  bool _actual = false;

  bool get _ready => _identity && _areas.every((done) => done);

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(14, color: p.ink2);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final size = jpegSize(widget.jpeg);

    final picture = LayoutBuilder(
      builder: (context, constraints) {
        if (size == null) return Image.memory(widget.jpeg);
        // Filling the width, or one pixel of the picture to one of the screen.
        final width = _actual
            ? size.width / MediaQuery.devicePixelRatioOf(context)
            : math.min(constraints.maxWidth, 1200.0);
        final height = width * size.height / size.width;
        final marked = SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(widget.jpeg, fit: BoxFit.fill, semanticLabel: WebGroups.previewTitle),
              for (final (i, box) in widget.boxes.indexed)
                Positioned(
                  left: box.left * width,
                  top: box.top * height,
                  width: box.width * width,
                  height: box.height * height,
                  child: WebCoverNumber(i + 1, fill: false),
                ),
            ],
          ),
        );
        return SingleChildScrollView(scrollDirection: Axis.horizontal, child: marked);
      },
    );

    final confirm = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebGroups.previewLead, style: soft),
        const SizedBox(height: 8),
        WebButton(
          label: _actual ? WebGroups.fitScreen : WebGroups.actualSize,
          kind: WebButtonKind.outline,
          onPressed: () => setState(() => _actual = !_actual),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _areas.length; i++)
          WebSwitchRow(
            label: WebGroups.confirmArea(i + 1),
            value: _areas[i],
            onChanged: (value) => setState(() => _areas[i] = value),
          ),
        Divider(color: p.rule),
        WebSwitchRow(
          label: WebGroups.confirmCovered,
          help: WebGroups.stillVisible,
          value: _identity,
          onChanged: (value) => setState(() => _identity = value),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            WebButton(
              label: WebGroups.send,
              kind: WebButtonKind.accent,
              icon: Icons.send_rounded,
              onPressed: _ready ? () => Navigator.pop(context, true) : null,
            ),
            WebButton(
              label: WebGroups.backToCover,
              kind: WebButtonKind.outline,
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ],
    );

    return Dialog.fullscreen(
      backgroundColor: p.sheet,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(WebGroups.previewTitle, style: WebType.display(24, color: p.ink)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: narrow
                  ? SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [picture, const SizedBox(height: 16), confirm],
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: SingleChildScrollView(child: picture)),
                        const SizedBox(width: 24),
                        SizedBox(width: 340, child: SingleChildScrollView(child: confirm)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
