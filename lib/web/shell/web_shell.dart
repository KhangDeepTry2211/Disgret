// 5.4 The web shell (spec 038): rail on top, the page below it (never wider than 1440 px), and a
// bottom bar instead of the pill when the window is narrower than 900 px.
import 'package:material_ui/material_ui.dart';

import '../web_config.dart';
import 'web_bottom_bar.dart';
import 'web_rail.dart';
import 'web_tabs.dart';

class WebShell extends StatelessWidget {
  const WebShell({required this.location, required this.onGo, required this.child, super.key});

  /// The current address, to know which tab is open.
  final String location;
  final ValueChanged<String> onGo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final index = WebRoutes.indexOf(location);
    void select(int i) => onGo(WebRoutes.tabs[i].path);
    return LayoutBuilder(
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
                onProfile: () => onGo(WebRoutes.settings),
                compact: compact,
              ),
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
          bottomNavigationBar: compact ? WebBottomBar(currentIndex: index, onSelect: select) : null,
        );
      },
    );
  }
}
