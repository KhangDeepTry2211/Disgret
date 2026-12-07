// 6.4 Covering the name and student number before a grade sheet is sent (spec 038 FR-053, board
// WebProof): drag over the picture, or add a box and move it with the keyboard. The boxes are
// painted into the pixels when the claim is sent; this only shows where they will be.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_group_strings.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';
import '../widgets/web_focus_ring.dart';
import '../widgets/web_focus_move.dart';

/// Smallest side of a box, as a fraction of the picture.
const double _smallest = .03;
const double _step = .02;

class WebRedaction extends StatefulWidget {
  const WebRedaction({
    required this.picture,
    required this.size,
    required this.boxes,
    required this.onChanged,
    super.key,
  });

  /// A JPEG and its size in pixels.
  final Uint8List picture;
  final Size size;

  /// Fractions of the picture.
  final List<Rect> boxes;
  final ValueChanged<List<Rect>> onChanged;

  @override
  State<WebRedaction> createState() => _WebRedactionState();
}

class _WebRedactionState extends State<WebRedaction> {
  Offset? _from;
  Rect? _drawing;
  final List<FocusNode> _nodes = [];

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  FocusNode _node(int i) {
    while (_nodes.length <= i) {
      _nodes.add(FocusNode(debugLabel: 'cover ${_nodes.length}'));
    }
    return _nodes[i];
  }

  static double _unit(double v) => v.clamp(0, 1).toDouble();

  static Rect _fit(Rect box) {
    final width = box.width.clamp(_smallest, 1.0);
    final height = box.height.clamp(_smallest, 1.0);
    return Rect.fromLTWH(box.left.clamp(0, 1 - width), box.top.clamp(0, 1 - height), width, height);
  }

  void _replace(int i, Rect box) => widget.onChanged([...widget.boxes]..[i] = _fit(box));

  void _remove(int i) => widget.onChanged([...widget.boxes]..removeAt(i));

  void _add() {
    final n = widget.boxes.length;
    final box = Rect.fromLTWH(.06, math.min(.06 + n * .1, .85), .4, .07);
    widget.onChanged([...widget.boxes, box]);
    webFocusAfterBuild(_node(n));
  }

  KeyEventResult _key(int i, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final box = widget.boxes[i];
    final resize = HardwareKeyboard.instance.isShiftPressed;
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => const Offset(-_step, 0),
      LogicalKeyboardKey.arrowRight => const Offset(_step, 0),
      LogicalKeyboardKey.arrowUp => const Offset(0, -_step),
      LogicalKeyboardKey.arrowDown => const Offset(0, _step),
      _ => null,
    };
    if (delta != null) {
      _replace(
        i,
        resize
            ? Rect.fromLTWH(box.left, box.top, box.width + delta.dx, box.height + delta.dy)
            : box.shift(delta),
      );
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.delete ||
        event.logicalKey == LogicalKeyboardKey.backspace) {
      _remove(i);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final soft = WebType.body(13, color: p.ink2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(WebGroups.cover, style: soft),
        const SizedBox(height: 6),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: AspectRatio(
              aspectRatio: widget.size.width / widget.size.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  Offset at(Offset local) => Offset(_unit(local.dx / w), _unit(local.dy / h));
                  Positioned place(Rect box, Widget child) => Positioned(
                    left: box.left * w,
                    top: box.top * h,
                    width: box.width * w,
                    height: box.height * h,
                    child: child,
                  );
                  return MouseRegion(
                    cursor: SystemMouseCursors.precise,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (d) => _from = at(d.localPosition),
                      onPanUpdate: (d) {
                        final from = _from;
                        if (from == null) return;
                        setState(() => _drawing = Rect.fromPoints(from, at(d.localPosition)));
                      },
                      onPanEnd: (_) {
                        final box = _drawing;
                        setState(() {
                          _drawing = null;
                          _from = null;
                        });
                        if (box != null && (box.width > .01 || box.height > .01)) {
                          widget.onChanged([...widget.boxes, _fit(box)]);
                        }
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(
                            widget.picture,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                            semanticLabel: WebGroups.step2,
                          ),
                          for (var i = 0; i < widget.boxes.length; i++)
                            place(
                              widget.boxes[i],
                              _Box(
                                label: WebGroups.coverName(i + 1),
                                focusNode: _node(i),
                                onKey: (event) => _key(i, event),
                              ),
                            ),
                          if (_drawing != null)
                            place(_drawing!, const ColoredBox(color: Color(0xCC000000))),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            WebButton(label: WebGroups.addCover, kind: WebButtonKind.outline, onPressed: _add),
            WebButton(
              label: WebGroups.removeCover,
              kind: WebButtonKind.link,
              onPressed: widget.boxes.isEmpty ? null : () => _remove(widget.boxes.length - 1),
            ),
            Semantics(
              liveRegion: true,
              child: Text(WebGroups.covered(widget.boxes.length), style: soft),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(WebGroups.coverKeys, style: soft),
      ],
    );
  }
}

class _Box extends StatefulWidget {
  const _Box({required this.label, required this.focusNode, required this.onKey});

  final String label;
  final FocusNode focusNode;
  final KeyEventResult Function(KeyEvent) onKey;

  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    focusable: true,
    child: Focus(
      focusNode: widget.focusNode,
      onKeyEvent: (_, event) => widget.onKey(event),
      onFocusChange: (value) => setState(() => _focused = value),
      child: GestureDetector(
        onTap: widget.focusNode.requestFocus,
        child: WebFocusRing(
          visible: _focused,
          radius: 2,
          child: const ColoredBox(color: Color(0xFF000000)),
        ),
      ),
    ),
  );
}
