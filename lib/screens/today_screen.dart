// 5.1 Màn Hôm nay. 5.3 Gret (feature 003). 5.4 Góc của Gret (feature 004).
// Answers only "what do I study now, and for how long" (spec 001 US1, ADR-0002): goal, next habit,
// planned minutes, a small streak and exactly ONE control into a session. The plan comes from
// sessionPlanProvider (lib/data/session_plan.dart).
// Spec 027 (Main and Dark boards, lead decisions D5–D8): a night band with the round Gret (tap to
// talk) and the header controls; below it one rounded sheet on the soft backdrop with "Tuần này",
// three stat cards (streak, minutes focused today, distractions today), the blue "Tiến độ hôm nay"
// card that holds the hold-to-start control and "Đổi kế hoạch", "Thói quen hôm nay" with the study
// place, and "Lối tắt". The living sea stays in Góc của Gret and on the map.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/date_utils.dart';
import '../data/guided_tour.dart';
import '../data/mascot_mood.dart';
import '../data/models/goal.dart';
import '../data/models/habit_log.dart';
import '../data/models/reel.dart';
import '../data/sea_time.dart';
import '../data/session_plan.dart';
import '../data/study_place.dart';
import '../data/today_tasks.dart';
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
import '../widgets/diji/dizzy_notices.dart';
import '../widgets/empty_goal_view.dart';
import '../widgets/habit_icon_view.dart';
import '../widgets/hold_to_start_button.dart';
import '../widgets/icon_tile.dart';
import '../widgets/mascot/gret_view.dart';
import '../widgets/mascot/mascot_bubbles.dart';
import '../widgets/mascot/mascot_look.dart';
import '../widgets/motion/staggered_entrance.dart';
import '../widgets/session_plan_sheet.dart';
import '../widgets/tour/tour_keys.dart';
import '../widgets/ui/ui.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(sessionPlanProvider);
    return Scaffold(
      body: switch (plan.state) {
        // Empty states keep their single call to action, on a glass card under the band.
        SessionPlanState.noGoal => const _TodayFrame(
          child: GlassCard(
            key: ValueKey('today-empty-card'),
            padding: EdgeInsets.zero,
            child: EmptyGoalView(),
          ),
        ),
        SessionPlanState.noHabit => _TodayFrame(
          child: GlassCard(
            key: const ValueKey('today-empty-card'),
            padding: EdgeInsets.zero,
            child: _NoHabitView(goal: plan.goal!),
          ),
        ),
        _ => _PlanView(plan: plan),
      },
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

/// The sea band with Gret and the header, then the rounded sheet holding [child]. The sea is a day
/// sea in light mode from 06:00 to 17:59, otherwise the night sea (spec 028). Gret's state follows
/// the sea's mood, or a short emote; tapping Gret calls [onGretTap].
class _TodayFrame extends ConsumerStatefulWidget {
  const _TodayFrame({required this.child, this.onGretTap, this.line});

  final Widget child;
  final VoidCallback? onGretTap;

  /// What Gret is saying, shown on the band beside Gret.
  final String? line;

  @override
  ConsumerState<_TodayFrame> createState() => _TodayFrameState();
}

class _TodayFrameState extends ConsumerState<_TodayFrame> {
  /// Redraws at the coming 06:00 or 18:00 while the screen stays open.
  Timer? _turn;
  DateTime? _turnAt;

  void _turnAtNextSwitch(DateTime now) {
    final at = SeaTime.nextSwitch(now);
    if (at == _turnAt) return;
    _turnAt = at;
    _turn?.cancel();
    _turn = Timer(at.difference(now), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _turn?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    // The floating tab bar sits over the bottom of the screen (spec 010).
    final bottomInset = media.padding.bottom;
    final width = media.size.width;
    final scale = width / AppNight.width;
    final mood = ref.watch(gretEmoteProvider) ?? ref.watch(seaStateProvider).mood;
    final now = ref.watch(clockProvider)();
    _turnAtNextSwitch(now);
    final day = Theme.of(context).brightness == Brightness.light && !SeaTime.isNight(now);
    final night = day ? AppNight.day : AppNight.of(context);
    final line = widget.line;
    final sheetTop = topInset + AppNight.sheetTop * scale;
    final curve = BorderRadius.vertical(
      top: Radius.elliptical(width / 2, AppNight.sheetCurve * scale),
    );

    // Status bar icons to suit the sky (there is no AppBar to set them): dark by day.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (day ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
        statusBarColor: AppColors.transparent,
      ),
      child: SingleChildScrollView(
        child: Stack(
          children: [
            // The band and the sky under the status bar.
            TourKeys.mark(
              TourTarget.sea,
              Column(
                children: [
                  Container(height: topInset, color: night.sky),
                  SeaBand(
                    day: day,
                    gret: GretView(state: GretState.of(mood), onTap: widget.onGretTap),
                    overlay: Stack(
                      children: [
                        // By day the white header needs navy glass under it.
                        Positioned(
                          left: AppSpacing.lg - AppSpacing.xs - (day ? AppSpacing.sm : 0),
                          right: AppSpacing.lg - AppSpacing.xs - (day ? AppSpacing.sm : 0),
                          top: AppSpacing.md - (day ? AppSpacing.sm : 0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: day ? AppNight.dayHeader : null,
                              borderRadius: AppRadius.pillBorder,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(day ? AppSpacing.sm : 0),
                              child: _BandHeader(day: day),
                            ),
                          ),
                        ),
                        if (line != null)
                          Positioned(
                            left: AppSpacing.lg - AppSpacing.xs,
                            top: AppNight.gretTop * scale,
                            width: AppNight.gretLeft * scale - AppSpacing.lg,
                            child: SpeechBubble(text: line),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: sheetTop),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: curve,
                  boxShadow: [
                    BoxShadow(
                      color: AppTokens.of(context).shadow,
                      blurRadius: 30,
                      offset: const Offset(0, -10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: curve,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: media.size.height - sheetTop),
                    child: SkyBackdrop(
                      child: Padding(
                        key: const ValueKey('today-sheet'),
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg - AppSpacing.xs,
                          AppSpacing.xl - 2,
                          AppSpacing.lg - AppSpacing.xs,
                          AppSpacing.xl + AppShell.tabBarHeight + bottomInset,
                        ),
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The band's top row: the DisGret mark with the greeting and the question, then Góc của Gret
/// (with the pearls) and Cài đặt as round glass buttons on the night sky.
class _BandHeader extends ConsumerWidget {
  const _BandHeader({required this.day});

  /// On the day sky the greeting uses full white.
  final bool day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final name = ref.watch(profileProvider)?.displayName ?? '';

    return Row(
      children: [
        const DisGretMark(
          size: AppButton.icon + 2,
          ring: AppColors.darkAccent,
          mark: AppColors.white,
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The question, then the greeting with the student's name (spec 007).
              Text(
                AppStrings.todayHeroTitle,
                style: theme.textTheme.titleMedium?.copyWith(color: AppColors.onNavy),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                AppStrings.greetingFor(now, name),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: day ? AppColors.onNavy : AppColors.onNavySecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const _CornerButton(),
        const SizedBox(width: AppSpacing.sm),
        TourKeys.mark(
          TourTarget.settings,
          RoundIconButton(
            icon: AppIcons.settings,
            tooltip: AppStrings.settings,
            variant: RoundIconVariant.onDark,
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ),
      ],
    );
  }
}

/// 5.4 The Góc của Gret button on the band, with the pearls the user has on a sun badge
/// (spec 004 FR-005).
class _CornerButton extends ConsumerWidget {
  const _CornerButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pearls = ref.watch(pearlBalanceProvider);
    return Stack(
      key: const ValueKey('today-corner'),
      clipBehavior: Clip.none,
      children: [
        RoundIconButton(
          icon: AppIcons.wardrobe,
          tooltip: AppStrings.cornerOpen,
          variant: RoundIconVariant.onDark,
          onPressed: () => context.push(AppRoutes.gretCorner),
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
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onSun),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Hôm nay with a plan. Tapping Gret makes Gret talk (spec 003 FR-010).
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(profileProvider)?.demoMode ?? false;

    return _TodayFrame(
      onGretTap: _talk,
      line: _line,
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
          // Spec 037: Dizzy's one-time messages, shown only when one is owed.
          const DizzyNotices(),
          const _WeekStrip(),
          const SizedBox(height: AppSpacing.md),
          TourKeys.mark(TourTarget.clarity, const _StatRow()),
          const SizedBox(height: AppSpacing.md),
          _ProgressCard(plan: widget.plan),
          const SizedBox(height: AppSpacing.lg),
          TourKeys.mark(TourTarget.todayTasks, const _TodayTasksSection()),
          TourKeys.mark(TourTarget.shortcuts, const _Shortcuts()),
        ],
      ),
    );
  }
}

/// "Tuần này" with seven day pills (T2–CN): today is the gradient pill; a day with study is tinted
/// and ticked; other days are glass. "Lịch" opens Tiến độ.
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              _DayChip(
                weekday: weekdayShort[i],
                day: monday.add(Duration(days: i)).day,
                isToday: i == today.weekday - 1,
                studied: studied.contains(dateOnly(monday.add(Duration(days: i)))),
              ),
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
    final tokens = AppTokens.of(context);
    final number = isToday ? AppColors.onNavy : (studied ? scheme.secondary : scheme.onSurface);
    final face = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('$day', style: theme.textTheme.titleMedium?.copyWith(color: number)),
        if (studied && !isToday) Icon(AppIcons.done, size: AppSpacing.md - 2, color: number),
      ],
    );

    return Column(
      children: [
        Text(
          weekday,
          style: theme.textTheme.labelMedium?.copyWith(
            color: isToday ? scheme.secondary : scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        SizedBox(
          width: AppToday.dayWidth,
          height: AppToday.dayHeight,
          child: isToday
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: tokens.buttonGradient,
                    borderRadius: AppRadius.pillBorder,
                    boxShadow: [
                      BoxShadow(
                        color: tokens.glow,
                        blurRadius: AppButton.glowBlurPressed,
                        offset: const Offset(0, AppButton.glowOffsetPressed + 1),
                      ),
                    ],
                  ),
                  child: face,
                )
              : GlassSurface(
                  borderRadius: AppRadius.pillBorder,
                  color: studied ? tokens.tint : null,
                  shadow: false,
                  child: face,
                ),
        ),
      ],
    );
  }
}

/// Three glass stat cards: the streak, the minutes focused today and today's distractions.
class _StatRow extends ConsumerWidget {
  const _StatRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(overallStreakProvider);
    final focus = ref.watch(todayFocusProvider);
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            key: const ValueKey('today-stat-streak'),
            icon: AppIcons.streak,
            value: streak,
            unit: AppStrings.unitDays,
            label: AppStrings.statStreak,
            semantics: AppStrings.streakSemantics(streak),
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: _StatCard(
            key: const ValueKey('today-stat-focus'),
            icon: AppIcons.clock,
            value: focus.minutes,
            unit: AppStrings.unitMinutes,
            label: AppStrings.statFocus,
          ),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: _StatCard(
            key: const ValueKey('today-stat-away'),
            icon: AppIcons.phone,
            value: focus.distractions,
            unit: AppStrings.unitTimes,
            label: AppStrings.statAway,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    this.semantics,
    super.key,
  });

  final IconData icon;
  final int value;
  final String unit;
  final String label;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Like the old clarity and streak cards, a tap opens Tiến độ.
    return Semantics(
      button: true,
      label: semantics ?? AppStrings.statSemantics(label, value, unit),
      excludeSemantics: true,
      child: Pressable(
        onTap: () => context.go(AppRoutes.progress),
        child: GlassCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm + 4,
            AppSpacing.sm,
            AppSpacing.sm + 2,
          ),
          child: Column(
            children: [
              Container(
                width: AppToday.statIcon,
                height: AppToday.statIcon,
                decoration: BoxDecoration(
                  color: AppTokens.of(context).tint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: AppButton.iconGlyph - 2, color: scheme.secondary),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$value', style: theme.textTheme.headlineLarge),
              ),
              Text(unit, style: theme.textTheme.bodySmall),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The blue "Tiến độ hôm nay" card: n/m done with one segment per habit due today, the next
/// habit, the hold-to-start control (the only way into a session, ADR-0002) and "Đổi kế hoạch".
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.plan});

  final SessionPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasks = TodayTasks.of(
      habits: ref.watch(habitsProvider),
      logs: ref.watch(habitLogsProvider),
      today: ref.watch(todayProvider),
    );
    final done = tasks.where((task) => task.done).length;
    final isReady = plan.state == SessionPlanState.ready;
    final habit = plan.habit?.name ?? '';
    final white = theme.textTheme.bodyMedium?.copyWith(color: AppColors.onNavy);

    final goal = plan.goal;
    final caption = theme.textTheme.bodySmall?.copyWith(color: AppColors.onNavySecondary);
    // Done or a rest day: say so; otherwise how many are left, then the next habit and minutes
    // (spec 001: goal, next habit and minutes stay visible on Hôm nay).
    final String? status = switch (plan.state) {
      SessionPlanState.allDoneToday => AppStrings.allDoneMessage,
      SessionPlanState.restDay => AppStrings.restDayMessage,
      _ when tasks.isNotEmpty => AppStrings.todayLeft(tasks.length - done),
      _ => null,
    };

    return GlassCard(
      key: const ValueKey('today-progress-card'),
      onBlue: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(switch (plan.state) {
                  SessionPlanState.allDoneToday => AppStrings.allDoneTitle,
                  SessionPlanState.restDay => AppStrings.restDayTitle,
                  _ => AppStrings.todayProgress,
                }, style: theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy)),
              ),
              if (tasks.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs - 1,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.navyGlass,
                    borderRadius: AppRadius.pillBorder,
                  ),
                  child: Text(
                    '$done/${tasks.length}',
                    style: theme.textTheme.labelLarge?.copyWith(color: AppColors.onNavy),
                  ),
                ),
            ],
          ),
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm + 2),
            Row(
              children: [
                for (var i = 0; i < tasks.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: Container(
                      height: AppToday.segment,
                      decoration: BoxDecoration(
                        color: i < done ? AppToday.segmentDone : AppToday.segmentTodo,
                        borderRadius: AppRadius.pillBorder,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          if (status != null)
            Text(status, style: white, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (habit.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Text(AppStrings.nextLabel, style: caption),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    habit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(color: AppColors.onNavy),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  AppStrings.minutes(plan.plannedMinutes),
                  style: theme.textTheme.titleSmall?.copyWith(color: AppToday.segmentDone),
                ),
              ],
            ),
          ],
          if (goal != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Icon(AppIcons.goal, size: AppSpacing.md, color: AppColors.onNavySecondary),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    goal.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: caption,
                  ),
                ),
              ],
            ),
            if (goal.identity.isNotEmpty)
              Text(
                AppStrings.identity(goal.identity),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: caption,
              ),
          ],
          const SizedBox(height: AppSpacing.sm + 2),
          TourKeys.mark(
            TourTarget.startButton,
            HoldToStartButton(
              key: const ValueKey('today-start-bar'),
              onBlue: true,
              title: isReady ? AppStrings.holdReady : AppStrings.extraSession,
              action: isReady ? AppStrings.start : AppStrings.holdMore,
              onStart: () => _openStudy(context, ref),
            ),
          ),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.onNavy),
              onPressed: () => showSessionPlanSheet(context),
              icon: const Icon(AppIcons.swapPlan, size: AppSpacing.md + 2),
              label: const Text(AppStrings.changePlan),
            ),
          ),
        ],
      ),
    );
  }
}

/// The study place as a glass pill: tapping it switches between Gret's sea and the café, kept for
/// the next sessions (spec 006 FR-002).
class _PlaceChip extends ConsumerWidget {
  const _PlaceChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final place = ref.watch(studyPlaceProvider);
    final inCafe = place == StudyPlace.cafe;

    return Semantics(
      button: true,
      child: Pressable(
        key: const ValueKey('today-place-chip'),
        onTap: () =>
            ref.read(studyPlaceProvider.notifier).choose(inCafe ? StudyPlace.sea : StudyPlace.cafe),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppButton.icon),
          child: GlassSurface(
            borderRadius: AppRadius.pillBorder,
            shadow: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    inCafe ? AppIcons.cafe : AppIcons.sea,
                    size: AppSpacing.md,
                    color: theme.colorScheme.secondary,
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
        ),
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

    return Padding(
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
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.lg),
          GradientPillButton(
            label: AppStrings.addHabit,
            icon: AppIcons.add,
            height: AppButton.compact,
            onPressed: () => context.push(AppRoutes.habitForm(goal.id)),
          ),
        ],
      ),
    );
  }
}

/// "Lối tắt" (spec 017): four tiles to the rest of DisGret on a glass card. None of them starts a
/// session (ADR-0002: the hold control stays the one way in).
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

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.shortcuts, style: theme.textTheme.titleMedium),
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
        child: Pressable(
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

/// "Thói quen hôm nay": the study place on the right, n/m done, then one glass row per habit due
/// today (icon tile, name, minutes and time, round tick). Tapping a row opens the habit; hidden
/// when nothing is scheduled.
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.todayTasks, style: theme.textTheme.titleLarge),
                    Text(
                      AppStrings.todayTasksDone(done, tasks.length),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const _PlaceChip(),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (final task in tasks) ...[
            _TaskRow(task: task),
            const SizedBox(height: AppSpacing.sm + 2),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task});

  final TodayTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final time = task.time;

    return Pressable(
      onTap: () => context.push(AppRoutes.habitDetail(task.habit.id)),
      child: GlassCard(
        radius: AppToday.rowRadius,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md - 2,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            Container(
              width: AppToday.rowIcon,
              height: AppToday.rowIcon,
              decoration: BoxDecoration(
                color: AppTokens.of(context).tint,
                borderRadius: AppRadius.smallBorder,
              ),
              alignment: Alignment.center,
              child: HabitIconView(
                icon: task.habit.icon,
                size: AppButton.iconGlyph,
                color: scheme.secondary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.todayTaskLine(task.habit.name, task.habit.minMinutesPerDay),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    time ?? AppStrings.ticketAnyTime,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _Tick(done: task.done),
          ],
        ),
      ),
    );
  }
}

/// Done: the bright cyan tick of the boards; not yet: an outlined circle. Read as text too.
class _Tick extends StatelessWidget {
  const _Tick({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: done ? AppStrings.ticketDone : AppStrings.ticketTodo,
      child: Container(
        width: AppToday.tick,
        height: AppToday.tick,
        decoration: BoxDecoration(
          gradient: done ? const LinearGradient(colors: AppToday.tickDone) : null,
          shape: BoxShape.circle,
          border: done ? null : Border.all(color: scheme.outline, width: 2),
        ),
        child: done
            ? const Icon(AppIcons.done, size: AppSpacing.md, color: AppToday.tickDoneText)
            : null,
      ),
    );
  }
}
