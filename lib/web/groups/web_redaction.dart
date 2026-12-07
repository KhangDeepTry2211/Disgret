// 6.4 Covering the name and student number before a grade sheet is sent (spec 038 FR-053, board
// WebProof): the header lines start covered; drag over the picture to add an area, drag an area to
// move it or its corner to resize it, or do all of it with the keyboard. The areas are painted into
// the pixels before the claim is shown back and sent; this only shows where they will be.
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_group_strings.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';
import '../widgets/web_focus_ring.dart';
import '../widgets/web_focus_move.dart';

/// Covered when a photo is chosen: grade sheets print the name, student number and class on top.
const Rect webHeaderCover = Rect.fromLTWH(.02, .02, .96, .18);

/// The side of the square that resizes an area with the mouse.
const double _handle = 28;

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

  /// The area being dragged by the mouse: where it was and where the pointer went down.
  ({Rect box, Offset down})? _grab;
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
    // The header first if it was taken away; then under it, each one lower than the last.
    final box = n == 0
        ? webHeaderCover
        : Rect.fromLTWH(.04, math.min(.22 + (n - 1) * .12, .88), .6, .1);
    widget.onChanged([...widget.boxes, box]);
    webFocusAfterBuild(_node(n));
  }

  /// Moves area [i], or only its bottom right corner, along with the pointer.
  Widget _dragged({
    required int i,
    required bool resize,
    required Size picture,
    required MouseCursor cursor,
    required Widget child,
  }) => MouseRegion(
    cursor: cursor,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onTap: _node(i).requestFocus,
      onPanStart: (d) {
        _node(i).requestFocus();
        _grab = (box: widget.boxes[i], down: d.globalPosition);
      },
      onPanUpdate: (d) {
        final grab = _grab;
        if (grab == null) return;
        // Measured from where the drag began, so no step is lost between two frames.
        final moved = d.globalPosition - grab.down;
        final dx = moved.dx / picture.width;
        final dy = moved.dy / picture.height;
        final box = grab.box;
        _replace(
          i,
          resize
              ? Rect.fromLTWH(
                  box.left,
                  box.top,
                  math.min(box.width + dx, 1 - box.left),
                  math.min(box.height + dy, 1 - box.top),
                )
              : box.shift(Offset(dx, dy)),
        );
      },
      onPanEnd: (_) => _grab = null,
      child: child,
    ),
  );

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
                      dragStartBehavior: DragStartBehavior.down,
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
                              _dragged(
                                i: i,
                                resize: false,
                                picture: Size(w, h),
                                cursor: SystemMouseCursors.move,
                                child: _Box(
                                  label: WebGroups.coverName(i + 1),
                                  number: i + 1,
                                  focusNode: _node(i),
                                  onKey: (event) => _key(i, event),
                                ),
                              ),
                            ),
                          // Corners after every area, so an overlap never hides one.
                          for (var i = 0; i < widget.boxes.length; i++)
                            Positioned(
                              left: math.min(widget.boxes[i].right * w, w) - _handle / 2,
                              top: math.min(widget.boxes[i].bottom * h, h) - _handle / 2,
                              width: _handle,
                              height: _handle,
                              child: ExcludeSemantics(
                                child: _dragged(
                                  i: i,
                                  resize: true,
                                  picture: Size(w, h),
                                  cursor: SystemMouseCursors.resizeUpLeftDownRight,
                                  child: Center(
                                    key: ValueKey('cover-handle-$i'),
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFFFFF),
                                        border: Border.all(width: 2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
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
  const _Box({
    required this.label,
    required this.number,
    required this.focusNode,
    required this.onKey,
  });

  final String label;
  final int number;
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
      child: WebFocusRing(visible: _focused, radius: 2, child: WebCoverNumber(widget.number)),
    ),
  );
}

/// The number of an area, white on its black.
class WebCoverNumber extends StatelessWidget {
  const WebCoverNumber(this.number, {this.fill = true, super.key});

  final int number;

  /// False over a picture whose pixels are already black there.
  final bool fill;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Color(fill ? 0xFF000000 : 0x00000000),
    child: ExcludeSemantics(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$number',
            style: WebType.body(14, weight: FontWeight.w700, color: const Color(0xFFFFFFFF)),
          ),
        ),
      ),
    ),
  );
}
