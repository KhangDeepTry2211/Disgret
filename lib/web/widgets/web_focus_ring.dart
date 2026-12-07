// 5.4 Focus ring (spec 038, accessibility): 2 px blue, 2 px offset, only for keyboard focus.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';

/// Draws the ring round [child] when [visible]. The ring sits outside the child's box, so it never
/// changes the layout.
class WebFocusRing extends StatelessWidget {
  const WebFocusRing({
    required this.visible,
    required this.child,
    this.radius = WebRadius.control,
    this.color,
    super.key,
  });

  final bool visible;
  final Widget child;
  final double radius;

  /// For a dark background where the blue ring would not show.
  final Color? color;

  static const double _offset = 2;
  static const double _width = 2;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? WebPalette.of(context).blue;
    return Stack(
      // The child keeps the constraints it was given, so a stretched button stays stretched.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        child,
        if (visible)
          Positioned(
            left: -(_offset + _width),
            top: -(_offset + _width),
            right: -(_offset + _width),
            bottom: -(_offset + _width),
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius + _offset + _width),
                  border: Border.all(color: color, width: _width),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
