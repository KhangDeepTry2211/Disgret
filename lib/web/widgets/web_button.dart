// 5.4 Web button (spec 038): press scales to .97 in 160 ms (transform only), keyboard focus shows
// the ring, Enter and Space activate. Kinds follow the boards: primary (ink), accent (lantern),
// outline, link, ghost (white text on the dark glass of the hero) and nightOutline (ghost with a
// white edge, on the dimmed page of Dizzy's return).
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';
import '../web_config.dart';
import 'web_focus_ring.dart';

enum WebButtonKind { primary, accent, outline, link, ghost, nightOutline }

class WebButton extends StatefulWidget {
  const WebButton({
    required this.label,
    required this.onPressed,
    this.kind = WebButtonKind.primary,
    this.icon,
    this.semanticLabel,
    this.height = WebSpacing.control,
    this.focusNode,
    this.onDimmedPage = false,
    super.key,
  });

  final String label;

  /// Null disables the button (it stays visible and says it is disabled).
  final VoidCallback? onPressed;
  final WebButtonKind kind;
  final IconData? icon;
  final String? semanticLabel;
  final double height;

  /// Lets a screen move the keyboard focus here.
  final FocusNode? focusNode;

  /// On Dizzy's return screen: a full pill with a white focus ring (board WebReturn).
  final bool onDimmedPage;

  @override
  State<WebButton> createState() => _WebButtonState();
}

class _WebButtonState extends State<WebButton> {
  bool _pressed = false;
  bool _keyboardFocus = false;
  bool _hovered = false;

  bool get _enabled => widget.onPressed != null;

  void _activate() => widget.onPressed?.call();

  @override
  Widget build(BuildContext context) {
    final palette = WebPalette.of(context);
    final (background, foreground, border) = switch (widget.kind) {
      WebButtonKind.primary => (palette.button, palette.onButton, null),
      WebButtonKind.accent => (palette.lamp, palette.onLamp, null),
      WebButtonKind.outline => (const Color(0x00000000), palette.ink, palette.ink),
      WebButtonKind.link => (const Color(0x00000000), palette.blue, null),
      WebButtonKind.ghost => (const Color(0x00000000), const Color(0xFFFFFFFF), null),
      WebButtonKind.nightOutline => (
        const Color(0x00000000),
        const Color(0xFFFFFFFF),
        const Color(0x99FFFFFF),
      ),
    };
    final disabled = !_enabled;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: foreground),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            style: WebType.body(15, weight: FontWeight.w600, color: foreground),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: _enabled ? _activate : null,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        enabled: _enabled,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _keyboardFocus = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate()),
          // On the web Enter arrives as this intent, Space as ActivateIntent.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => _activate()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTap: _enabled ? _activate : null,
          child: AnimatedScale(
            scale: _pressed ? WebConfig.pressScale : 1,
            duration: animate ? WebConfig.pressDuration : Duration.zero,
            curve: WebConfig.ease,
            child: WebFocusRing(
              visible: _keyboardFocus,
              radius: widget.onDimmedPage ? WebRadius.pill : WebRadius.control,
              color: widget.onDimmedPage ? const Color(0xFFFFFFFF) : null,
              child: Opacity(
                opacity: disabled ? .45 : 1,
                child: Container(
                  height: widget.height,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.kind == WebButtonKind.link ? 4 : 20,
                  ),
                  decoration: BoxDecoration(
                    color: widget.kind == WebButtonKind.outline && _hovered && _enabled
                        ? palette.blueTint
                        : background,
                    borderRadius: BorderRadius.circular(
                      widget.onDimmedPage ? WebRadius.pill : WebRadius.control,
                    ),
                    border: border == null ? null : Border.all(color: border),
                  ),
                  // As wide as its words; a parent that stretches it still gets them centred.
                  child: Center(widthFactor: 1, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
