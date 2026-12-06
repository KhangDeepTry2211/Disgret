// 5.1 Màn Hôm nay. 5.3 Gret và biển sống (feature 003). 5.4 Góc của Gret (feature 004).
// Answers only "what do I study now, and for how long" (spec 001 US1, ADR-0002): goal, next habit,
// planned minutes, a small streak and exactly ONE control into a session. The plan comes from
// sessionPlanProvider (lib/data/session_plan.dart). Feature 003 adds the living sea on top: Gret,
// the clarity ring and the streak card (spec 003 FR-009, FR-010). The sea fills the top of the
// screen behind a transparent header; the wardrobe button sits in the header so it never covers
// what Gret says.
// Spec 025: Gret's sea stays on top as a tank; below it one continuous sheet carries the plan
// card (laid out like the reference video's search form), today's tasks as tickets and the
// shortcuts.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mascot_mood.dart';
import '../data/models/goal.dart';
import '../data/models/habit_log.dart';
import '../data/models/reel.dart';
import '../data/sea_time.dart';
import '../data/date_utils.dart';
import '../data/session_plan.dart';
import '../data/today_tasks.dart';
import '../data/study_place.dart';
import '../data/guided_tour.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/gret_corner_providers.dart';
import '../providers/gret_emote_provider.dart';
import '../providers/launch_providers.dart';
import '../providers/reminder_providers.dart';
import '../providers/sea_cafe_providers.dart';
import '../providers/sea_providers.dart';
import '../router/app_router.dart';
import '../services/focus_session_timer.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/empty_goal_view.dart';
import '../widgets/habit_icon_view.dart';
import '../widgets/hold_to_start_button.dart';
import '../widgets/icon_tile.dart';
import '../widgets/mascot/mascot_bubbles.dart';
import '../widgets/mascot/mascot_look.dart';
import '../widgets/motion/staggered_entrance.dart';
import '../widgets/navy_app_bar.dart';
import '../widgets/sea/clarity_card.dart';
import '../widgets/sea/sea_scene.dart';
import '../widgets/session_plan_sheet.dart';
import '../widgets/streak_card.dart';
import '../widgets/tour/tour_keys.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(sessionPlanProvider);
    // A plan opens on the collapsing navy header (spec 025); the empty states keep the sky header.
    if (plan.state != SessionPlanState.noGoal && plan.state != SessionPlanState.noHabit) {
      return Scaffold(body: _PlanView(plan: plan));
    }
    final now = ref.watch(clockProvider)();
    final name = ref.watch(profileProvider)?.displayName ?? '';
    // The header sits on the sky, which follows the clock rather than dark mode (spec 013).
    final sky = AppTheme.forSky(night: SeaTime.isNight(now));

    final header = AppBar(
      toolbarHeight: AppToday.headerHeight,
      // Transparent over the sea; the sky's surface once the cards scroll under it.
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? sky.colorScheme.surface
            : AppColors.transparent,
      ),
      surfaceTintColor: AppColors.transparent,
      // Text and icons follow the sky, not the navy app bar of the other screens (spec 025).
      foregroundColor: sky.colorScheme.onSurface,
      iconTheme: IconThemeData(color: sky.colorScheme.onSurface),
      actionsIconTheme: IconThemeData(color: sky.colorScheme.onSurface),
      titleTextStyle: sky.textTheme.titleLarge,
      centerTitle: false,
      // No divider across the sky.
      shape: const Border(),
      // Status bar icons readable on the day sky (dark) and the night sky (light).
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.transparent,
        statusBarIconBrightness: sky.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        statusBarBrightness: sky.brightness,
      ),
      title: Row(
        children: [
          const AppLogo(size: 36),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Spec 025: the greeting with the student's name (spec 007), then the big question,
                // like the reference's "Good afternoon / Where are you going?".
                Text(
                  AppStrings.greetingFor(now, name),
                  style: sky.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  AppStrings.todayHeroTitle,
                  style: sky.textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        const _CornerButton(),
        TourKeys.mark(
          TourTarget.settings,
          IconButton(
            icon: const Icon(AppIcons.settings),
            tooltip: AppStrings.settings,
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ),
      ],
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: header.preferredSize,
        child: Theme(data: sky, child: header),
      ),
      body: switch (plan.state) {
        SessionPlanState.noGoal => const _WithSea(child: EmptyGoalView()),
        SessionPlanState.noHabit => _WithSea(child: _NoHabitView(goal: plan.goal!)),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// 5.4 The Góc của Gret button in the header, with the pearls the user has (spec 004 FR-005).
class _CornerButton extends ConsumerWidget {
  const _CornerButton({this.glass = false});

  /// On the navy header: translucent with white text (spec 025).
  final bool glass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pearls = ref.watch(pearlBalanceProvider);

    // On the navy header: a round glass button like the others, with the pearls on a sun badge.
    if (glass) {
      return Tooltip(
        message: AppStrings.cornerOpen,
        child: SizedBox.square(
          dimension: AppHeader.actionButton,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: AppColors.navyGlass,
                shape: const CircleBorder(side: BorderSide(color: AppColors.navyGlassBorder)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push(AppRoutes.gretCorner),
                  child: const Center(
                    child: Icon(AppIcons.wardrobe, color: AppColors.onNavy, size: AppStatCard.icon),
                  ),
                ),
              ),
              Positioned(
                top: -AppSpacing.xs,
                right: -AppSpacing.xs,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 1),
                    decoration: const BoxDecoration(
                      color: AppColors.sun,
                      borderRadius: AppRadius.pillBorder,
                    ),
                    child: Text(
                      '$pearls',
                      style: theme.textTheme.labelSmall?.copyWith(color: AppColors.onSun),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Tooltip(
      message: AppStrings.cornerOpen,
      child: Material(
        color: theme.colorScheme.surface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.gretCorner),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.wardrobe, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Text('$pearls', style: theme.textTheme.labelLarge),
                Icon(AppIcons.pearl, size: AppSpacing.md, color: AppColors.sun),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty states keep their single call to action, on a card over a calm full-screen sea.
class _WithSea extends StatelessWidget {
  const _WithSea({required this.child});

  final Widget child;

  /// A neutral, half-clear sea: nothing has been planned yet.
  static const double _calmClarity = 55;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        const Positioned.fill(
          child: SeaScene(
            clarity: _calmClarity,
            mood: MascotMood.neutral,
            variant: SeaSceneVariant.full,
            gretAlignment: AppMascot.todayGretAlignment,
            skyShare: AppMascot.todaySkyShare,
          ),
        ),
        Column(
          children: [
            SizedBox(height: MediaQuery.sizeOf(context).height * AppMascot.todayCardsTop),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md + bottomInset,
                ),
                child: DecoratedBox(
                  key: const ValueKey('today-empty-card'),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    borderRadius: AppRadius.cardBorder,
                  ),
                  child: ClipRRect(borderRadius: AppRadius.cardBorder, child: child),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Bắt đầu" (or the secondary extra-session action): opens the motivation step before a session,
/// or the running session if there is one (no second session, FR-008).
void _openStudy(BuildContext context, WidgetRef ref) {
  if (ref.read(focusSessionProvider).isRunning) {
    context.go(AppRoutes.focus);
  } else {
    context.push(AppRoutes.motivationFor(ReelContext.start));
  }
}

/// Spec 025 (the lead's reference video, "Select Flight"): Hôm nay opens on a tall header that
/// collapses as the page scrolls up. Gret's living sea is its background under a navy veil; on it
/// sit the title between two round glass buttons, a dashed route that curves up with a glowing
/// trail and a plane that has flown as far as today's tasks are done, the greeting and the plan
/// ("25 phút · T7, 29/11"), and the habit and the goal in big type at the bottom corners. Below:
/// "Tuần này" with seven day chips, the clarity and streak fields, "Việc hôm nay" with the
/// study-place chip and the tickets, and "Lối tắt". The hold-to-start pill sits in a bottom bar
/// above the tab bar. Tapping Gret makes Gret talk (spec 003 FR-010); the sea's animations pause
/// while the page scrolls.
class _PlanView extends ConsumerStatefulWidget {
  const _PlanView({required this.plan});

  final SessionPlan plan;

  @override
  ConsumerState<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends ConsumerState<_PlanView> {
  final math.Random _random = math.Random();
  Timer? _hide;
  String? _line;

  /// Taps so far: every third one is a wink instead of love (spec 020).
  int _taps = 0;

  /// True from the start to the end of a scroll: the sea's tickers are muted then.
  final ValueNotifier<bool> _scrolling = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    // Gret winks at the morning greeting when DisGret opens with its launch screen, once per app
    // run (spec 020).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(launchScreenProvider)) return;
      ref.read(gretEmoteProvider.notifier).greet(ref.read(clockProvider)());
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollStartNotification) _scrolling.value = true;
    if (notification is ScrollEndNotification) _scrolling.value = false;
    return false;
  }

  void _talk() {
    final lines = MascotLook.lines(ref.read(seaStateProvider).mood);
    _taps++;
    ref.read(gretEmoteProvider.notifier).show(_taps % 3 == 0 ? MascotMood.wink : MascotMood.love);
    _hide?.cancel();
    setState(() => _line = lines[_random.nextInt(lines.length)]);
    _hide = Timer(AppMotion.speechBubble, () {
      if (mounted) setState(() => _line = null);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _scrolling.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    // The floating tab bar sits over the bottom of the screen (spec 010).
    final bottomInset = media.padding.bottom;
    final screenHeight = media.size.height;
    final isReady = plan.state == SessionPlanState.ready;
    final isDemo = ref.watch(profileProvider)?.demoMode ?? false;
    final sea = ref.watch(seaStateProvider);
    final look = ref.watch(gretLookProvider);
    final streak = ref.watch(overallStreakProvider);
    final line = _line;

    final scene = ValueListenableBuilder<bool>(
      valueListenable: _scrolling,
      builder: (context, scrolling, scene) => TickerMode(enabled: !scrolling, child: scene!),
      child: SeaScene(
        clarity: sea.clarity,
        mood: sea.mood,
        variant: SeaSceneVariant.full,
        look: look,
        gretAlignment: AppToday.gretAlignment,
        skyShare: AppMascot.todaySkyShare,
        onMascotTap: _talk,
        showHome: true,
        // Below the header's top bar, so the line is never hidden behind it.
        overlay: line == null
            ? null
            : Padding(
                padding: EdgeInsets.only(top: topInset + kToolbarHeight),
                child: SpeechBubble(text: line),
              ),
      ),
    );

    final body = Padding(
      key: const ValueKey('today-sheet'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: StaggeredEntrance(
        children: [
          if (isDemo) ...[
            Text(
              AppStrings.demoHint(FocusSessionTimer.demoSecondsPerMinute),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.secondary),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (!isReady) ...[_DayStatus(state: plan.state), const SizedBox(height: AppSpacing.md)],
          const _WeekStrip(),
          const SizedBox(height: AppSpacing.md),
          TourKeys.mark(
            TourTarget.clarity,
            Row(
              children: [
                Expanded(
                  child: ClarityCard(
                    clarity: sea.clarity,
                    compact: true,
                    onTap: () => context.go(AppRoutes.progress),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StreakCard(
                    days: streak,
                    compact: true,
                    onTap: () => context.go(AppRoutes.progress),
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: () => showSessionPlanSheet(context),
              icon: const Icon(AppIcons.swapPlan, size: AppSpacing.md + 2),
              label: const Text(AppStrings.changePlan),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TourKeys.mark(TourTarget.todayTasks, const _TodayTasksSection()),
          TourKeys.mark(TourTarget.shortcuts, const _Shortcuts()),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: CustomScrollView(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TodayHeaderDelegate(
                    maxHeight: screenHeight * AppToday.headerShare,
                    minHeight: topInset + kToolbarHeight + AppSpacing.sm,
                    builder: (context, collapse) => TourKeys.mark(
                      TourTarget.sea,
                      _TodayHeader(
                        plan: plan,
                        scene: scene,
                        collapse: collapse,
                        screenHeight: screenHeight,
                        journeyHeight:
                            screenHeight * AppToday.headerShare - topInset - kToolbarHeight,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: body),
              ],
            ),
          ),
        ),
        // The bottom bar, like the reference's "price / Continue" bar: exactly one control leads
        // into a session (FR-004, SC-002), always reachable above the tab bar. When today is done
        // or a rest day, it offers an extra session. Hold to start (spec 018).
        ColoredBox(
          key: const ValueKey('today-start-bar'),
          color: Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.md + bottomInset,
            ),
            child: TourKeys.mark(
              TourTarget.startButton,
              HoldToStartButton(
                title: isReady ? AppStrings.holdReady : AppStrings.extraSession,
                action: isReady ? AppStrings.start : AppStrings.holdMore,
                onStart: () => _openStudy(context, ref),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The header grows from [minHeight] to [maxHeight]; [builder] gets how far it has collapsed
/// (0 = open, 1 = only the top bar left).
class _TodayHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TodayHeaderDelegate({required this.maxHeight, required this.minHeight, required this.builder});

  final double maxHeight;
  final double minHeight;
  final Widget Function(BuildContext context, double collapse) builder;

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final collapse = (shrinkOffset / (maxHeight - minHeight)).clamp(0.0, 1.0);
    return builder(context, collapse);
  }

  @override
  bool shouldRebuild(_TodayHeaderDelegate oldDelegate) => true;
}

/// The header itself: the sea clipped with big rounded bottom corners, the navy veil, the top bar
/// and the journey. As it collapses the veil turns solid navy and the journey slides up and fades.
class _TodayHeader extends ConsumerWidget {
  const _TodayHeader({
    required this.plan,
    required this.scene,
    required this.collapse,
    required this.screenHeight,
    required this.journeyHeight,
  });

  final SessionPlan plan;
  final Widget scene;
  final double collapse;
  final double screenHeight;
  final double journeyHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final name = ref.watch(profileProvider)?.displayName ?? '';
    final tasks = TodayTasks.of(
      habits: ref.watch(habitsProvider),
      logs: ref.watch(habitLogsProvider),
      today: ref.watch(todayProvider),
    );
    final done = tasks.where((task) => task.done).length;
    final share = tasks.isEmpty ? 0.0 : done / tasks.length;
    final radius =
        AppToday.tankRadius - (AppToday.tankRadius - AppToday.tankRadiusCollapsed) * collapse;
    final goal = plan.goal!;

    return ClipRRect(
      key: const ValueKey('today-tank'),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The sea keeps the full screen size, so Gret and the sky sit where they always did.
          OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: screenHeight,
            maxHeight: screenHeight,
            child: scene,
          ),
          // The navy veil: darker at the top (title) and the bottom (big type), light over Gret;
          // it turns solid navy as the header collapses.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.42, 0.62, 1],
                  colors: [
                    AppColors.navyDeep.withValues(alpha: 0.82),
                    AppColors.navy.withValues(alpha: 0.18),
                    AppColors.navy.withValues(alpha: 0.18),
                    AppColors.navyDeep.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Opacity(
              opacity: collapse,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.headerGradientOf(context)),
              ),
            ),
          ),
          // The journey, anchored to the bottom: it slides up under the top bar and fades.
          Positioned.fill(
            top: MediaQuery.paddingOf(context).top + kToolbarHeight,
            child: IgnorePointer(
              child: Opacity(
                opacity: (1 - collapse * 1.6).clamp(0.0, 1.0),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: journeyHeight,
                    maxHeight: journeyHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: _HeaderJourney(
                        progress: share,
                        greeting: AppStrings.greetingFor(now, name),
                        minutes: AppStrings.minutes(plan.plannedMinutes),
                        day: AppStrings.headerDay(now),
                        habit: plan.habit?.name ?? '',
                        goal: goal.title,
                        identity: goal.identity.isEmpty ? null : AppStrings.identity(goal.identity),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // The top bar: settings and the change-plan button as round glass buttons, the title in
          // the middle, the Góc của Gret pill.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AppBar(
              backgroundColor: AppColors.transparent,
              surfaceTintColor: AppColors.transparent,
              foregroundColor: AppColors.onNavy,
              shape: const Border(),
              centerTitle: true,
              titleTextStyle: theme.textTheme.titleMedium?.copyWith(color: AppColors.onNavy),
              leadingWidth: AppHeader.actionButton + AppSpacing.md + AppSpacing.sm,
              leading: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: Center(
                  child: TourKeys.mark(
                    TourTarget.settings,
                    GlassIconButton(
                      icon: AppIcons.settings,
                      tooltip: AppStrings.settings,
                      onPressed: () => context.push(AppRoutes.settings),
                    ),
                  ),
                ),
              ),
              title: const Text(AppStrings.todayHeroTitle),
              actions: [
                const _CornerButton(glass: true),
                const SizedBox(width: AppSpacing.sm),
                GlassIconButton(
                  icon: AppIcons.tune,
                  tooltip: AppStrings.changePlan,
                  onPressed: () => showSessionPlanSheet(context),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The middle of the header: the route that curves up with the plane, the greeting and the plan
/// line, and the habit and the goal in big type at the bottom corners.
class _HeaderJourney extends StatelessWidget {
  const _HeaderJourney({
    required this.progress,
    required this.greeting,
    required this.minutes,
    required this.day,
    required this.habit,
    required this.goal,
    this.identity,
  });

  /// Share of today's tasks done, 0–1: how far the plane has flown.
  final double progress;
  final String greeting;

  /// The planned minutes and the day, for example "25 phút" and " · T7, 29/11".
  final String minutes;
  final String day;
  final String habit;
  final String goal;
  final String? identity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: AppColors.onNavySecondary);
    final big = theme.textTheme.headlineMedium?.copyWith(color: AppColors.onNavy);
    final planStyle = theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy);

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final arcBase = box.maxHeight * AppToday.arcBase;
        final arcPeak = box.maxHeight * AppToday.arcPeak;
        final inset = width * AppToday.arcInset;
        final route = _Route(
          start: Offset(inset, arcBase),
          end: Offset(width - inset, arcBase),
          peak: arcPeak,
        );
        final t = AppToday.planeStart + (AppToday.planeEnd - AppToday.planeStart) * progress;
        final plane = route.at(t);
        final slope = route.slope(t);
        final cornerWidth = width * AppToday.cornerShare;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _JourneyPainter(route: route, t: t),
              ),
            ),
            Positioned(
              left: plane.dx - AppToday.planeSize / 2,
              top: plane.dy - AppToday.planeSize / 2,
              child: Transform.rotate(
                angle: math.atan2(slope.dy, slope.dx) + math.pi / 2,
                child: const Icon(
                  AppIcons.journey,
                  size: AppToday.planeSize,
                  color: AppColors.onNavy,
                  shadows: [Shadow(color: AppColors.journeyGlow, blurRadius: 12)],
                ),
              ),
            ),
            // The greeting and the plan line under the top of the curve.
            Positioned(
              left: 0,
              right: 0,
              top: arcPeak + AppSpacing.lg + AppSpacing.xs,
              child: Column(
                children: [
                  Text(greeting, style: small, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(minutes, style: planStyle),
                      Flexible(
                        child: Text(
                          day,
                          style: planStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              width: cornerWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.fieldHabit, style: small),
                  Text(habit, style: big, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              width: cornerWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.fieldGoal, style: small),
                  Text(
                    goal,
                    style: big,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                  if (identity != null)
                    Text(
                      identity!,
                      style: small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A quadratic curve from [start] to [end] whose middle reaches [peak] (a y value).
class _Route {
  _Route({required this.start, required this.end, required double peak})
    : control = Offset((start.dx + end.dx) / 2, 2 * peak - (start.dy + end.dy) / 2);

  final Offset start;
  final Offset end;
  final Offset control;

  Offset at(double t) => start * ((1 - t) * (1 - t)) + control * (2 * (1 - t) * t) + end * (t * t);

  /// Direction of travel at [t].
  Offset slope(double t) => (control - start) * (2 * (1 - t)) + (end - control) * (2 * t);
}

/// The whole route dashed and faint, then the part already flown as a glowing trail, with a
/// haloed dot at the start and a small ring at the end.
class _JourneyPainter extends CustomPainter {
  _JourneyPainter({required this.route, required this.t});

  final _Route route;
  final double t;

  static const int _steps = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = AppColors.onNavy.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _steps; i += 2) {
      canvas.drawLine(route.at(i / _steps), route.at((i + 1) / _steps), dash);
    }

    final trail = Path()..moveTo(route.start.dx, route.start.dy);
    final flown = (t * _steps).round();
    for (var i = 1; i <= flown; i++) {
      final point = route.at(i / _steps);
      trail.lineTo(point.dx, point.dy);
    }
    final shader = LinearGradient(
      colors: [AppColors.journeyGlow.withValues(alpha: 0), AppColors.journeyGlow],
    ).createShader(Rect.fromPoints(route.start, route.at(t)));
    canvas.drawPath(
      trail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..shader = shader
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      trail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..shader = shader,
    );

    canvas.drawCircle(
      route.start,
      AppToday.ticketDot * 2.5,
      Paint()..color = AppColors.onNavy.withValues(alpha: 0.18),
    );
    canvas.drawCircle(route.start, AppToday.ticketDot, Paint()..color = AppColors.onNavy);
    canvas.drawCircle(
      route.end,
      AppToday.ticketDot * 2.5,
      Paint()..color = AppColors.onNavy.withValues(alpha: 0.12),
    );
    canvas.drawCircle(route.end, AppToday.ticketDot, Paint()..color = AppColors.onNavy);
  }

  @override
  bool shouldRepaint(_JourneyPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.route.start != route.start ||
      oldDelegate.route.end != route.end ||
      oldDelegate.route.control != route.control;
}

/// "Tuần này" with seven day chips (T2–CN), like the reference's "Flight Date": today is a navy
/// chip; a dot under a day means something was studied that day. "Lịch" opens Tiến độ.
class _WeekStrip extends ConsumerWidget {
  const _WeekStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final logs = ref.watch(habitLogsProvider);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final studied = {
      for (final log in logs)
        if (log.source.countsAsDone || log.source == HabitLogSource.focus) dateOnly(log.date),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(AppStrings.weekTitle, style: theme.textTheme.titleLarge)),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
              onPressed: () => context.go(AppRoutes.progress),
              child: const Text(AppStrings.calendarLink),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: _DayChip(
                  weekday: weekdayShort[i],
                  day: monday.add(Duration(days: i)).day,
                  isToday: i == today.weekday - 1,
                  studied: studied.contains(dateOnly(monday.add(Duration(days: i)))),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.weekday,
    required this.day,
    required this.isToday,
    required this.studied,
  });

  final String weekday;
  final int day;
  final bool isToday;
  final bool studied;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = isToday ? AppColors.onNavy : scheme.onSurface;

    return Container(
      height: AppToday.dayChip,
      decoration: BoxDecoration(
        gradient: isToday ? AppColors.buttonGradientOf(context) : null,
        color: isToday ? null : scheme.surfaceContainer,
        borderRadius: AppToday.fieldBorder,
        border: isToday ? null : Border.all(color: scheme.outlineVariant),
        boxShadow: isToday ? AppColors.softShadowOf(context, blur: 12, y: 4) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            weekday,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isToday ? AppColors.onNavySecondary : scheme.onSurfaceVariant,
            ),
          ),
          Text('$day', style: theme.textTheme.titleMedium?.copyWith(color: foreground)),
          const SizedBox(height: 2),
          Container(
            width: AppToday.ticketDot,
            height: AppToday.ticketDot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: studied
                  ? (isToday ? AppColors.onNavy : scheme.tertiary)
                  : AppColors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}

/// The study place as a white pill with an icon, like the reference's "Economy" button: tapping it
/// switches between Gret's sea and the café, kept for the next sessions (spec 006 FR-002).
class _PlaceChip extends ConsumerWidget {
  const _PlaceChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final place = ref.watch(studyPlaceProvider);
    final inCafe = place == StudyPlace.cafe;

    return Material(
      color: scheme.surfaceContainer,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('today-place-chip'),
        onTap: () =>
            ref.read(studyPlaceProvider.notifier).choose(inCafe ? StudyPlace.sea : StudyPlace.cafe),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                inCafe ? AppIcons.cafe : AppIcons.sea,
                size: AppSpacing.md,
                color: scheme.secondary,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                inCafe ? AppStrings.nextPlaceCafe : AppStrings.fieldPlaceSea,
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today is complete, or a rest day by schedule.
class _DayStatus extends StatelessWidget {
  const _DayStatus({required this.state});

  final SessionPlanState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDone = state == SessionPlanState.allDoneToday;

    return Container(
      padding: const EdgeInsets.all(AppToday.fieldPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppToday.fieldBorder,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isDone ? AppIcons.check : AppIcons.breakTime, color: theme.colorScheme.tertiary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDone ? AppStrings.allDoneTitle : AppStrings.restDayTitle,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isDone ? AppStrings.allDoneMessage : AppStrings.restDayMessage,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoHabitView extends StatelessWidget {
  const _NoHabitView({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.habits, size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.noHabitTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              AppStrings.noHabitMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              icon: const Icon(AppIcons.add),
              label: const Text(AppStrings.addHabit),
              onPressed: () => context.push(AppRoutes.habitForm(goal.id)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Lối tắt" (spec 017): four pastel tiles to the rest of DisGret. None of them starts a session
/// (ADR-0002: "Bắt đầu" stays the one way in).
class _Shortcuts extends ConsumerWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pearls = ref.watch(pearlBalanceProvider);
    final today = ref.watch(todayProvider);
    final remindersLeft = ref
        .watch(reminderPlanProvider)
        .where((reminder) => dateOnly(reminder.at) == today)
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.shortcuts, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                _Shortcut(
                  key: const ValueKey('shortcut-map'),
                  icon: AppIcons.map,
                  colour: AppHabitColors.of(0),
                  label: AppStrings.shortcutMap,
                  onTap: () => context.push(AppRoutes.seaMap),
                ),
                _Shortcut(
                  key: const ValueKey('shortcut-corner'),
                  icon: AppIcons.wardrobe,
                  colour: AppHabitColors.of(6),
                  label: AppStrings.shortcutCorner,
                  tag: pearls > 0 ? '$pearls' : null,
                  onTap: () => context.push(AppRoutes.gretCorner),
                ),
                _Shortcut(
                  key: const ValueKey('shortcut-reminders'),
                  icon: AppIcons.bell,
                  colour: AppHabitColors.of(9),
                  label: AppStrings.shortcutReminders,
                  badge: remindersLeft,
                  onTap: () => context.go(AppRoutes.habits),
                ),
                _Shortcut(
                  key: const ValueKey('shortcut-progress'),
                  icon: AppIcons.stats,
                  colour: AppHabitColors.of(4),
                  label: AppStrings.shortcutProgress,
                  onTap: () => context.go(AppRoutes.progress),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.colour,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.tag,
    super.key,
  });

  final IconData icon;
  final HabitColor colour;
  final String label;
  final VoidCallback onTap;
  final int badge;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: AppRadius.cardBorder,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                IconTile(icon: icon, colour: colour, badge: badge, tag: tag),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Việc hôm nay" (spec 017; spec 025 lays it out like the reference's "Popular routes"): a title
/// with "Xem tất cả", n/m done with a thin bar, then one ticket per habit scheduled today. Tapping
/// a ticket opens the habit; hidden when nothing is scheduled.
class _TodayTasksSection extends ConsumerWidget {
  const _TodayTasksSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasks = TodayTasks.of(
      habits: ref.watch(habitsProvider),
      logs: ref.watch(habitLogsProvider),
      today: ref.watch(todayProvider),
    );
    if (tasks.isEmpty) return const SizedBox.shrink();
    final done = tasks.where((task) => task.done).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(AppStrings.todayTasks, style: theme.textTheme.titleLarge)),
              // Like the reference's "Economy" button next to "6 Airlines".
              const _PlaceChip(),
            ],
          ),
          Row(
            children: [
              Text(AppStrings.todayTasksDone(done, tasks.length), style: theme.textTheme.bodySmall),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.pillBorder,
                  child: LinearProgressIndicator(
                    value: done / tasks.length,
                    minHeight: 4,
                    color: theme.colorScheme.tertiary,
                    backgroundColor: AppColors.heatOf(context).first,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final task in tasks) ...[
            _TaskTicket(task: task),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// One task as a ticket, like the reference's flight tickets: a two-part navy strip (the habit and
/// minutes, and a "HÔM NAY" tab) with rounded tops; below, the study time and the status joined
/// by a route that curves up with the habit's icon at its top; then a perforated edge with two
/// notches and a side stub with the minutes and the round tick.
class _TaskTicket extends StatelessWidget {
  const _TaskTicket({required this.task});

  final TodayTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caption = theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
    const top = BorderRadius.vertical(top: Radius.circular(AppToday.ticketRadius));

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(AppToday.ticketRadius)),
        boxShadow: AppColors.softShadowOf(context, blur: 16, y: 4),
      ),
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: const BorderRadius.all(Radius.circular(AppToday.ticketRadius)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.habitDetail(task.habit.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The two-part strip, each part with its own rounded top corners.
              SizedBox(
                height: AppToday.ticketStrip,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: AppColors.headerGradientOf(context),
                          borderRadius: top,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppStrings.todayTaskLine(task.habit.name, task.habit.minMinutesPerDay),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.onNavy,
                            decoration: task.done ? TextDecoration.lineThrough : null,
                            decorationColor: AppColors.onNavy,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Container(
                      width: AppToday.ticketSide,
                      decoration: BoxDecoration(
                        gradient: AppColors.headerGradientOf(context),
                        borderRadius: top,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        AppStrings.ticketToday,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.onNavySecondary,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm + 4,
                          AppSpacing.sm,
                          AppSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(AppStrings.ticketTime, style: caption),
                                const Spacer(),
                                Text(AppStrings.ticketStatus, style: caption),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  task.time ?? AppStrings.ticketAnyTime,
                                  style: theme.textTheme.titleLarge,
                                ),
                                Expanded(child: _CurvedRoute(icon: task.habit.icon)),
                                Text(
                                  task.done ? AppStrings.ticketDone : AppStrings.ticketTodo,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: task.done ? scheme.tertiary : scheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const _Perforation(),
                    SizedBox(
                      width: AppToday.ticketSide,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(AppStrings.ticketMinutes, style: caption),
                            Text(
                              '${task.habit.minMinutesPerDay}',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: scheme.secondary,
                              ),
                            ),
                            Text(AppStrings.ticketPerDay, style: caption),
                            const SizedBox(height: AppSpacing.xs),
                            _Tick(done: task.done),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ticket's perforated edge: a dashed vertical line with a notch cut at the top and bottom.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const notch = AppToday.ticketDot * 3;
    return SizedBox(
      width: notch,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: notch / 2 + 2,
            bottom: notch / 2 + 2,
            child: CustomPaint(painter: _VerticalDashPainter(scheme.outline)),
          ),
          // Half circles in the page colour, as if punched out of the ticket.
          for (final top in [true, false])
            Positioned(
              top: top ? -notch / 2 : null,
              bottom: top ? null : -notch / 2,
              child: Container(
                width: notch,
                height: notch,
                decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }
}

class _VerticalDashPainter extends CustomPainter {
  _VerticalDashPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 1.2;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += AppToday.ticketDash + AppToday.ticketDashGap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, math.min(y + AppToday.ticketDash, size.height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_VerticalDashPainter oldDelegate) => oldDelegate.colour != colour;
}

/// The route between the study time and the status: a curve that bows up, solid with a fading
/// gradient for the first half and dashed for the rest, a filled dot at the start, a ring at the
/// end, and the habit's icon riding at its top (the plane in the reference).
class _CurvedRoute extends StatelessWidget {
  const _CurvedRoute({required this.icon});

  final String icon;

  static const double _height = 42;
  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final baseline = _height - AppToday.ticketDot - 2;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _RoutePainter(
                    line: scheme.tertiary,
                    dashes: scheme.outline,
                    baseline: baseline,
                  ),
                ),
              ),
              Positioned(
                left: width / 2 - _iconSize / 2,
                top: baseline - AppToday.ticketArc - _iconSize / 2,
                child: HabitIconView(icon: icon, size: _iconSize, color: scheme.secondary),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({required this.line, required this.dashes, required this.baseline});

  final Color line;
  final Color dashes;
  final double baseline;

  static const int _steps = 40;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = AppSpacing.sm;
    final start = Offset(inset, baseline);
    final end = Offset(size.width - inset, baseline);
    // A quadratic curve whose top (at t = 0.5) is ticketArc above the baseline.
    final control = Offset(size.width / 2, baseline - 2 * AppToday.ticketArc);
    Offset at(double t) =>
        start * ((1 - t) * (1 - t)) + control * (2 * (1 - t) * t) + end * (t * t);

    // First half: solid, fading in from the start.
    final solid = Path()..moveTo(start.dx, start.dy);
    for (var i = 1; i <= _steps ~/ 2; i++) {
      final point = at(i / _steps);
      solid.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      solid,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [line.withValues(alpha: 0.35), line])
            .createShader(Rect.fromPoints(start, at(0.5))),
    );

    // Second half: dashed.
    final dash = Paint()
      ..color = dashes
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = _steps ~/ 2 + 1; i < _steps; i += 2) {
      canvas.drawLine(at(i / _steps), at((i + 1) / _steps), dash);
    }

    canvas.drawCircle(start, AppToday.ticketDot, Paint()..color = line);
    canvas.drawCircle(
      end,
      AppToday.ticketDot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = dashes,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) =>
      oldDelegate.line != line || oldDelegate.dashes != dashes || oldDelegate.baseline != baseline;
}

class _Tick extends StatelessWidget {
  const _Tick({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: AppIconTile.badge + 2,
      height: AppIconTile.badge + 2,
      decoration: BoxDecoration(
        color: done ? scheme.primary : null,
        shape: BoxShape.circle,
        border: done ? null : Border.all(color: scheme.outline, width: 1.5),
      ),
      child: done
          ? Icon(AppIcons.done, size: AppIconTile.badge - 4, color: scheme.onPrimary)
          : null,
    );
  }
}
