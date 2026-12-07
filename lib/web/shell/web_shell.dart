// 5.4 The web shell (spec 038): rail on top, the page below it (never wider than 1440 px), and a
// bottom bar instead of the pill when the window is narrower than 900 px.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../../theme/web_theme.dart';
import '../web_config.dart';
import 'web_bottom_bar.dart';
import 'web_network.dart';
import 'web_rail.dart';
import 'web_tabs.dart';

class WebShell extends StatefulWidget {
  const WebShell({required this.location, required this.onGo, required this.child, super.key});

  /// The current address, to know which tab is open.
  final String location;
  final ValueChanged<String> onGo;
  final Widget child;

  @override
  State<WebShell> createState() => _WebShellState();
}

class _WebShellState extends State<WebShell> {
  /// Keeps the keyboard focus in the shell's own scope.
  ///
  /// The page below sits in an inner navigator whose scope takes the focus when a page opens.
  /// Tab stays inside the scope it starts in, so without this anchor it could never reach the rail
  /// and the pill nav. The anchor is not a tab stop itself.
  final FocusNode _anchor = FocusNode(debugLabel: 'web shell', skipTraversal: true);

  @override
  void initState() {
    super.initState();
    _claimFocus();
  }

  @override
  void didUpdateWidget(WebShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      // The new page's route takes the focus when it opens; give it back to what had it.
      final held = FocusManager.instance.primaryFocus;
      _claimFocus(restore: _anchor.hasFocus && held != _anchor ? held : null);
    }
  }

  @override
  void dispose() {
    _anchor.dispose();
    super.dispose();
  }

  /// Takes the focus back after the page's route has settled, unless it is already in the shell
  /// (for example on a nav tab the user just opened with Enter).
  void _claimFocus({FocusNode? restore}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final back = restore != null && restore.context?.mounted == true ? restore : _anchor;
      if (!_anchor.hasFocus || back != _anchor) back.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = WebRoutes.indexOf(widget.location);
    void select(int i) => widget.onGo(WebRoutes.tabs[i].path);
    final onGo = widget.onGo;
    final child = widget.child;
    return Focus(
      focusNode: _anchor,
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < WebConfig.narrowBreakpoint;
          return Scaffold(
            body: Column(
              children: [
                WebRail(
                  currentIndex: index,
                  onSelect: select,
                  onShop: () => onGo(WebRoutes.shop),
                  onSettings: () => onGo(WebRoutes.settings),
                  onProfile: () => onGo(WebRoutes.profile),
                  compact: compact,
                ),
                const _OfflineBanner(),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: WebConfig.contentMaxWidth),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: compact
                ? WebBottomBar(currentIndex: index, onSelect: select)
                : null,
          );
        },
      ),
    );
  }
}

class _OfflineBanner extends ConsumerWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(webOnlineProvider)) return const SizedBox.shrink();
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: p.blueTint,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 18, color: p.ink),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                WebStrings.offline,
                style: WebType.body(14, weight: FontWeight.w600, color: p.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
