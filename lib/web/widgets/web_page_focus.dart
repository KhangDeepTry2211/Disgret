// 5.4 A keyboard stop for a page with nothing to press (spec 038 SC-006). Without one, Tab stays in
// the page's empty focus scope and never returns to the navigation.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';

/// A tab stop only while its page has no other.
class _OnlyWhenAlone extends FocusNode {
  _OnlyWhenAlone() : super(debugLabel: 'empty page');

  @override
  bool get skipTraversal =>
      enclosingScope?.descendants.any(
        (node) => node != this && node.canRequestFocus && !node.skipTraversal,
      ) ??
      true;
}

class WebPageFocus extends StatefulWidget {
  const WebPageFocus({required this.child, super.key});

  final Widget child;

  @override
  State<WebPageFocus> createState() => _WebPageFocusState();
}

class _WebPageFocusState extends State<WebPageFocus> {
  final _OnlyWhenAlone _node = _OnlyWhenAlone();
  bool _ring = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: _node,
    includeFocusSemantics: false,
    onShowFocusHighlight: (value) => setState(() => _ring = value),
    // Inside the page's edges, where it can be seen.
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: _ring && _node.hasPrimaryFocus
            ? Border.all(color: WebPalette.of(context).blue, width: 2)
            : null,
      ),
      child: widget.child,
    ),
  );
}
