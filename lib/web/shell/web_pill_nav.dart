// 5.4 Floating pill nav (spec 038, board WebNavStates): five round tabs with icons only. The active
// tab is filled and its icon turns lantern yellow. Hovering a tab or focusing it with the keyboard
// slides its name open in 220 ms. Tab switches themselves are not animated (used all day).
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../../theme/web_theme.dart';
import '../web_config.dart';
import '../widgets/web_focus_ring.dart';
import 'web_tabs.dart';

class WebPillNav extends StatelessWidget {
  const WebPillNav({required this.currentIndex, required this.onSelect, super.key});

  /// -1 when no tab is current (shop, settings).
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: WebStrings.navLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.sheet,
          borderRadius: BorderRadius.circular(WebRadius.pill),
          boxShadow: [
            BoxShadow(color: p.rule, spreadRadius: 1),
            BoxShadow(
              color: p.shadow.withValues(alpha: .4),
              offset: const Offset(0, 14),
              blurRadius: 32,
              spreadRadius: -16,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < WebRoutes.tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                WebNavItem(
                  tab: WebRoutes.tabs[i],
                  selected: i == currentIndex,
                  onTap: () => onSelect(i),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One tab of the pill.
class WebNavItem extends StatefulWidget {
  const WebNavItem({required this.tab, required this.selected, required this.onTap, super.key});

  final WebTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<WebNavItem> createState() => _WebNavItemState();
}

class _WebNavItemState extends State<WebNavItem> with SingleTickerProviderStateMixin {
  bool _hovered = false;
  bool _keyboardFocus = false;
  bool _pressed = false;
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: WebConfig.navLabelDuration,
  );
  late final CurvedAnimation _slide = CurvedAnimation(parent: _open, curve: WebConfig.ease);

  bool get _expanded => _hovered || _keyboardFocus;

  void _sync() {
    final animate = !MediaQuery.disableAnimationsOf(context);
    // Keyboard moves repeat all day: the name appears at once. Only the mouse gets the slide.
    if (!animate || _keyboardFocus) {
      _open.value = _expanded ? 1 : 0;
    } else if (_expanded) {
      _open.forward();
    } else {
      _open.reverse();
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    final selected = widget.selected;
    final foreground = selected ? p.onButton : p.ink2;
    final iconColor = selected ? p.activeIcon : p.ink2;
    final background = selected ? p.button : (_hovered ? p.blueTint : const Color(0x00000000));
    return Semantics(
      button: true,
      enabled: true,
      focusable: true,
      selected: selected,
      label: widget.tab.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          setState(() => _hovered = v);
          _sync();
        },
        onShowFocusHighlight: (v) {
          setState(() => _keyboardFocus = v);
          _sync();
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap()),
          // On the web Enter arrives as this intent, Space as ActivateIntent.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => widget.onTap(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? WebConfig.pressScale : 1,
            duration: animate ? WebConfig.pressDuration : Duration.zero,
            curve: WebConfig.ease,
            child: WebFocusRing(
              visible: _keyboardFocus,
              radius: WebRadius.pill,
              child: AnimatedContainer(
                duration: animate ? WebConfig.navColorDuration : Duration.zero,
                height: WebSpacing.control,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(WebRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.tab.icon, size: 20, color: iconColor),
                    AnimatedBuilder(
                      animation: _slide,
                      builder: (context, child) => ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: _slide.value,
                          child: Opacity(
                            opacity: Curves.easeOut.transform(_slide.value),
                            child: child,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Text(
                          widget.tab.label,
                          maxLines: 1,
                          softWrap: false,
                          style: WebType.body(
                            15,
                            weight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: foreground,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
