// 5.4 Sheet and skeleton (spec 038): the rounded white card of the boards and its loading state.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';

/// A card with radius 24, a hairline on top and a soft shadow underneath.
class WebSheet extends StatelessWidget {
  const WebSheet({
    required this.child,
    this.padding = const EdgeInsets.all(28),
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Names the card for screen readers when it groups content.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: p.sheet,
        borderRadius: BorderRadius.circular(WebRadius.sheet),
        boxShadow: [
          BoxShadow(color: p.rule, offset: const Offset(0, 1)),
          BoxShadow(
            color: p.shadow.withValues(alpha: .35),
            offset: const Offset(0, 18),
            blurRadius: 40,
            spreadRadius: -26,
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    // Tab finishes one card before it goes to the one beside it.
    final group = FocusTraversalGroup(child: card);
    if (semanticLabel == null) return group;
    return Semantics(container: true, label: semanticLabel, child: group);
  }
}

/// A placeholder block that pulses (opacity only) while content loads. Still when animations are
/// off.
class WebSkeleton extends StatefulWidget {
  const WebSkeleton({this.width, this.height = 16, this.radius = 8, super.key});

  final double? width;
  final double height;
  final double radius;

  @override
  State<WebSkeleton> createState() => _WebSkeletonState();
}

class _WebSkeletonState extends State<WebSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: .55, end: 1).animate(_controller),
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: p.rule,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      ),
    );
  }
}
