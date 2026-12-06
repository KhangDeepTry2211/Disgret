// 5.4 Theme reveal (spec 038): when the student flips light and dark, a circle of the new
// background grows from the toggle (it scales, from 4% of its size, never from nothing), the theme
// changes under it, and the circle fades out. Transform and opacity only. With animations off the
// theme changes at once.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../web_config.dart';

class ThemeReveal extends StatefulWidget {
  const ThemeReveal({required this.child, super.key});

  final Widget child;

  static ThemeRevealState of(BuildContext context) =>
      context.findAncestorStateOfType<ThemeRevealState>()!;

  @override
  State<ThemeReveal> createState() => ThemeRevealState();
}

class ThemeRevealState extends State<ThemeReveal> with TickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: WebConfig.themeRevealDuration,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: WebConfig.navLabelFade,
  );
  Offset _center = Offset.zero;
  Color _color = const Color(0x00000000);
  bool _active = false;
  bool _busy = false;

  /// Plays the circle from [center] (global position) in [color], calls [apply] when it covers the
  /// page, then fades out.
  Future<void> reveal({
    required Offset center,
    required Color color,
    required VoidCallback apply,
  }) async {
    if (_busy) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      apply();
      return;
    }
    final box = context.findRenderObject()! as RenderBox;
    setState(() {
      _busy = true;
      _active = true;
      _center = box.globalToLocal(center);
      _color = color;
    });
    _fade.value = 0;
    await _grow.forward(from: 0);
    apply();
    await WidgetsBinding.instance.endOfFrame;
    await _fade.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _active = false;
      _busy = false;
    });
  }

  @override
  void dispose() {
    _grow.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_active)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = box.biggest;
                    final reach = [
                      Offset.zero,
                      Offset(size.width, 0),
                      Offset(0, size.height),
                      Offset(size.width, size.height),
                    ].map((corner) => (corner - _center).distance).reduce(math.max);
                    return AnimatedBuilder(
                      animation: Listenable.merge([_grow, _fade]),
                      builder: (context, _) => Stack(
                        children: [
                          Positioned(
                            left: _center.dx - reach,
                            top: _center.dy - reach,
                            width: reach * 2,
                            height: reach * 2,
                            child: Opacity(
                              opacity: 1 - _fade.value,
                              child: Transform.scale(
                                scale: 0.04 + 0.96 * WebConfig.ease.transform(_grow.value),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
