// 5.4 A pressable region (spec 038): press scale .97 in 160 ms, keyboard focus ring, hover tint,
// Enter and Space activate, one Vietnamese label for screen readers.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';
import '../web_config.dart';
import 'web_focus_ring.dart';

class WebPressable extends StatefulWidget {
  const WebPressable({
    required this.semanticLabel,
    required this.onTap,
    required this.builder,
    this.radius = WebRadius.pill,
    this.selected,
    this.focusNode,
    super.key,
  });

  final String semanticLabel;
  final VoidCallback? onTap;
  final double radius;
  final bool? selected;

  /// Builds the face; [hovered] lets it tint itself.
  final Widget Function(BuildContext context, bool hovered) builder;

  /// Lets a screen move the keyboard focus here.
  final FocusNode? focusNode;

  @override
  State<WebPressable> createState() => _WebPressableState();
}

class _WebPressableState extends State<WebPressable> {
  bool _pressed = false;
  bool _hovered = false;
  bool _keyboardFocus = false;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _keyboardFocus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call()),
          // On the web Enter arrives as this intent, Space as ActivateIntent.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => widget.onTap?.call(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? WebConfig.pressScale : 1,
            duration: animate ? WebConfig.pressDuration : Duration.zero,
            curve: WebConfig.ease,
            child: WebFocusRing(
              visible: _keyboardFocus,
              radius: widget.radius,
              child: widget.builder(context, _hovered),
            ),
          ),
        ),
      ),
    );
  }
}
