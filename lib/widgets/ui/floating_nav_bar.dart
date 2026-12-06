// 5.1 Floating tab bar (spec 026, Main board): a glass pill floating over the content with
// icon-only tabs; the selected tab sits in the primary gradient pill, which glides to the tab
// chosen. It wraps Material's NavigationBar, so screen readers get each tab's label and its
// "selected" state (never colour alone).
// Lead's request (2026-12-05): an optional [centre] widget (the hold-to-start button) sits in the
// exact middle of the bar, in a disabled slot between the first [centreAfter] tabs and the rest.
// Later that day: the button is bigger than the bar and rises [AppShell.centreLift] above it.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'glass.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.centre,
    this.centreAfter = 0,
    super.key,
  });

  /// Index in [destinations] (the centre slot is not counted).
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// NavigationDestination widgets (icon + label); a destination may be wrapped (tour keys).
  final List<Widget> destinations;

  /// Drawn in the middle of the bar, between the first [centreAfter] destinations and the rest.
  final Widget? centre;
  final int centreAfter;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final centre = this.centre;
    // The centre gets its own slot, a disabled destination nobody can select.
    final slots = <Widget>[
      if (centre == null)
        ...destinations
      else ...[
        ...destinations.take(centreAfter),
        const NavigationDestination(
          key: ValueKey('nav-centre-slot'),
          enabled: false,
          icon: SizedBox.shrink(),
          label: '',
        ),
        ...destinations.skip(centreAfter),
      ],
    ];
    int toSlot(int index) => centre != null && index >= centreAfter ? index + 1 : index;
    int fromSlot(int slot) => centre != null && slot > centreAfter ? slot - 1 : slot;
    final count = slots.length;
    final selectedSlot = toSlot(selectedIndex);
    final maxWidth = centre != null
        ? AppShell.maxWidthWithCentre
        : count > 3
        ? AppShell.maxWidthFour
        : AppShell.maxWidth;

    final bar = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: GlassSurface(
          borderRadius: AppRadius.pillBorder,
          color: tokens.nav,
          solid: tokens.navSolid,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppShell.barPadding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // A narrow slot (many tabs) gets a narrower pill, so pills never overlap.
                final slotWidth = constraints.maxWidth / count;
                final pillWidth = math.min(AppShell.pillWidth, slotWidth - AppSpacing.xs);
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedAlign(
                        duration: AppMotion.of(context, AppMotion.tabPill),
                        curve: AppEasing.inOut,
                        alignment: Alignment(
                          count > 1 ? -1 + 2 * selectedSlot / (count - 1) : 0,
                          0,
                        ),
                        child: FractionallySizedBox(
                          widthFactor: 1 / count,
                          heightFactor: 1,
                          child: Center(
                            child: Container(
                              key: const ValueKey('tab-pill'),
                              width: pillWidth,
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
                      selectedIndex: selectedSlot,
                      onDestinationSelected: (slot) => onDestinationSelected(fromSlot(slot)),
                      destinations: slots,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    if (centre == null) return bar;
    // The lift is part of this widget's height, so the part of the button above the bar answers
    // touches too; beside the button it stays see-through and lets touches reach the page.
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppShell.centreLift),
          child: bar,
        ),
        centre,
      ],
    );
  }
}
