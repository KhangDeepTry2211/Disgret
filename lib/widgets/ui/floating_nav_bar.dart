// 5.1 Floating tab bar (spec 026, Main board): a glass pill floating over the content with three
// icon-only tabs; the selected tab sits in the primary gradient pill, which glides to the tab
// chosen. It wraps Material's NavigationBar, so screen readers get each tab's label and its
// "selected" state (never colour alone).
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'glass.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// NavigationDestination widgets (icon + label); a destination may be wrapped (tour keys).
  final List<Widget> destinations;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final count = destinations.length;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: count > 3 ? AppShell.maxWidthFour : AppShell.maxWidth,
        ),
        child: GlassSurface(
          borderRadius: AppRadius.pillBorder,
          color: tokens.nav,
          solid: tokens.navSolid,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppShell.barPadding),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: AppMotion.of(context, AppMotion.tabPill),
                    curve: AppEasing.inOut,
                    alignment: Alignment(count > 1 ? -1 + 2 * selectedIndex / (count - 1) : 0, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: Center(
                        child: Container(
                          key: const ValueKey('tab-pill'),
                          width: AppShell.pillWidth,
                          height: AppShell.pillHeight,
                          decoration: BoxDecoration(
                            gradient: tokens.buttonGradient,
                            borderRadius: AppRadius.pillBorder,
                            boxShadow: [
                              BoxShadow(
                                color: tokens.glow,
                                blurRadius: AppButton.glowBlurPressed,
                                offset: const Offset(0, AppButton.glowOffsetPressed),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                NavigationBar(
                  height: AppShell.tabBarHeight,
                  backgroundColor: AppColors.transparent,
                  elevation: 0,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  destinations: destinations,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
