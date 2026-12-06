// 5.1 Khung chính.
// Bottom bar with three tabs: Hôm nay / Thói quen / Tiến độ (ADR-0002), and a fourth, Bạn bè, for
// signed-in students (spec 034, ADR-0019). While a session runs, the running-session banner sits just above the bar (spec 001 FR-008). The level-up dialog is parked
// (ADR-0004).
// 5.7 The guided tour (spec 022) is drawn over the whole shell, tab bar included.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/guided_tour.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/friends_providers.dart';
import '../providers/tour_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/running_session_banner.dart';
import '../widgets/tour/guided_tour_overlay.dart';
import '../widgets/tour/tour_keys.dart';
import '../data/session_plan.dart';
import '../router/app_router.dart';
import '../widgets/hold_to_start_button.dart';
import '../widgets/ui/floating_nav_bar.dart';
import 'today_screen.dart';

class MainShell extends ConsumerWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const int _friendsIndex = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A waiting tour starts once Hôm nay is on screen (spec 022 FR-001).
    if (navigationShell.currentIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) ref.read(guidedTourProvider.notifier).startIfPending();
      });
    }

    // 6.4 The friends tab exists only while signed in; signing out leaves it (spec 034 FR-001).
    final signedIn = ref.watch(myUidProvider) != null;
    final hidden = !signedIn && navigationShell.currentIndex == _friendsIndex;
    if (hidden) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) navigationShell.goBranch(0);
      });
    }

    // 5.1 (spec 010): the tab bar floats over the content, inset from the edges with rounded
    // corners; the body runs behind it and screens pad their last controls by
    // MediaQuery.paddingOf(context).bottom.
    // Two tabs on each side of the hold-to-start button. The fourth is Bạn bè when signed in;
    // otherwise Cài đặt sits there and opens its screen (it is not a tab). Signed in, Cài đặt is a
    // round button on the Hôm nay band instead (lead's choice, 2026-12-06: option A).
    final settingsIndex = signedIn ? null : _friendsIndex;
    // Without a goal or a habit Hôm nay keeps its single "create" call, so there is no start yet:
    // the bar then has no middle slot and its tabs share the width.
    final canStart = ref.watch(
      sessionPlanProvider.select(
        (plan) => plan.state != SessionPlanState.noGoal && plan.state != SessionPlanState.noHabit,
      ),
    );
    final shell = Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppShell.bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(borderRadius: AppRadius.cardBorder, child: const RunningSessionBanner()),
              const SizedBox(height: AppSpacing.xs),
              // Spec 026: the floating glass bar with the gradient pill (lib/widgets/ui).
              FloatingNavBar(
                selectedIndex: hidden ? 0 : navigationShell.currentIndex,
                onDestinationSelected: (index) {
                  if (index == settingsIndex) {
                    context.push(AppRoutes.settings);
                    return;
                  }
                  navigationShell.goBranch(
                    index,
                    // Bấm lại tab đang mở thì quay về đầu tab đó.
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
                // The hold-to-start button in the middle, as big as the bar (2026-12-05).
                centre: canStart ? const _StartButton() : null,
                centreAfter: 2,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(AppIcons.home),
                    label: AppStrings.tabToday,
                  ),
                  const _TourTab(TourTarget.habitsTab, AppIcons.habits, AppStrings.tabHabits),
                  const _TourTab(TourTarget.progressTab, AppIcons.stats, AppStrings.tabProgress),
                  if (signedIn)
                    const NavigationDestination(
                      icon: Icon(AppIcons.friends),
                      label: AppStrings.tabFriends,
                    )
                  else
                    const _TourTab(TourTarget.settings, AppIcons.settings, AppStrings.settings),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        shell,
        const Positioned.fill(child: GuidedTourOverlay()),
      ],
    );
  }
}

/// A tab the guided tour spotlights. Its long-press Tooltip (as NavigationBar draws it) sits
/// outside the tour's GlobalKey: when the middle slot or Bạn bè appears the tabs shift, and a
/// Tooltip moved along with a GlobalKey breaks the semantics tree (2026-12-05).
class _TourTab extends StatelessWidget {
  const _TourTab(this.target, this.icon, this.label);

  final TourTarget target;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      verticalOffset: 42,
      excludeFromSemantics: true,
      preferBelow: false,
      child: TourKeys.mark(
        target,
        // An empty tooltip: NavigationBar then adds none of its own inside the key.
        NavigationDestination(icon: Icon(icon), label: label, tooltip: ''),
      ),
    );
  }
}

/// "Giữ để Bắt đầu" (or "Học thêm" once today's plan is done) in the middle of the tab bar: the
/// single way into a study session (ADR-0002), on every tab.
class _StartButton extends ConsumerWidget {
  const _StartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isReady = ref.watch(sessionPlanProvider).state == SessionPlanState.ready;
    return TourKeys.mark(
      TourTarget.startButton,
      HoldToStartButton(
        key: const ValueKey('today-start-bar'),
        round: true,
        title: isReady ? AppStrings.holdReady : AppStrings.extraSession,
        action: isReady ? AppStrings.start : AppStrings.holdMore,
        onStart: () => openStudy(context, ref),
      ),
    );
  }
}
