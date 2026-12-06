// 5.3 Motion helpers (spec 026, HANDOFF "Emil rules"): press feedback and entrances. Only scale and
// opacity animate; with "remove animations" every change shows at once.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Shrinks its child to [AppButton.pressScale] while pressed (160 ms, strong ease-out), so the UI
/// answers the finger at once. Semantics stay with the child.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onTap,
    this.excludeFromSemantics = false,
    super.key,
  });

  final Widget child;

  /// Null disables the press (no shrink, no tap).
  final VoidCallback? onTap;

  /// Leaves the tap out of the semantics tree, for when a [Semantics] around a part of the child
  /// gives it (a row whose tick is a control of its own).
  final bool excludeFromSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: widget.excludeFromSemantics,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? AppButton.pressScale : 1,
        duration: AppMotion.of(context, AppMotion.press),
        curve: AppEasing.out,
        child: widget.child,
      ),
    );
  }
}

/// Fades its child in from [AppEasing.enterScale] (never from nothing) over [AppMotion.enter],
/// after an optional [delay] (keep stagger steps short, 30–80 ms). Shows at once when animations
/// are removed.
class FadeScaleIn extends StatefulWidget {
  const FadeScaleIn({required this.child, this.delay = Duration.zero, super.key});

  final Widget child;
  final Duration delay;

  @override
  State<FadeScaleIn> createState() => _FadeScaleInState();
}

class _FadeScaleInState extends State<FadeScaleIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.enter,
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: AppEasing.out);
  bool _started = false;
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delay = Timer(widget.delay, _controller.forward);
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: ScaleTransition(
        scale: Tween<double>(begin: AppEasing.enterScale, end: 1).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
