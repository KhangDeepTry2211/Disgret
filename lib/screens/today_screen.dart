// 5.1 Màn Hôm nay. 5.3 Gret (feature 003). 5.4 Góc của Gret (feature 004).
// Answers only "what do I study now, and for how long" (spec 001 US1, ADR-0002): goal, next habit,
// planned minutes, a small streak and exactly ONE control into a session. The plan comes from
// sessionPlanProvider (lib/data/session_plan.dart).
// Spec 027 (Main and Dark boards, lead decisions D5–D8): a night band with the round Gret (tap to
// talk) and the header controls; below it one rounded sheet on the soft backdrop.
// Lead's request (2026-12-05), to make Hôm nay tidier: the header greets the student with one line
// of numbers (streak, minutes focused today, distractions today); Gret says what comes next and
// points at the hold-to-start button in the middle of the tab bar; one blue card holds today's
// progress and habits; the study place is one row under it. "Tuần này", the three stat cards and
// "Lối tắt" are gone (the map stays on Thói quen, Góc của Gret on the header).
// Lead's choice after the UI/UX review (2026-12-05, "Cho tick thật"): the round tick at the end of
// a habit row marks it done for today, with "Hoàn tác"; the rest of the row opens the habit.
// Lead's choice for the empty sea (2026-12-05, "A: Nhà của Gret"): Gret's home stands on a sandy
// sea floor along the sheet's curve, with the decorations placed in Góc của Gret ([_SeaFloor]).
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/guided_tour.dart';
import '../data/habit_progress.dart';
import '../data/mascot_mood.dart';
import '../data/models/goal.dart';
import '../data/models/reel.dart';
import '../data/sea_time.dart';
import '../data/session_plan.dart';
import '../data/study_place.dart';
import '../data/today_tasks.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/focus_session_provider.dart';
import '../providers/friends_providers.dart';
import '../providers/gret_corner_providers.dart';
import '../providers/gret_emote_provider.dart';
import '../providers/launch_providers.dart';
import '../providers/sea_cafe_providers.dart';
import '../providers/sea_providers.dart';
import '../router/app_router.dart';
import '../services/focus_session_timer.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_goal_view.dart';
import '../widgets/habit_icon_view.dart';
import '../widgets/mascot/gret_view.dart';
import '../widgets/mascot/mascot_bubbles.dart';
import '../widgets/mascot/mascot_look.dart';
import '../widgets/sea/gret_home.dart';
import '../widgets/motion/bubble_burst.dart';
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
void openStudy(BuildContext context, WidgetRef ref) {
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
    // The floating tab bar sits over the bottom of the screen (spec 010); the shell's Scaffold
    // extends its body under the bar, so this padding already includes the bar.
    final bottomInset = media.padding.bottom;
    final width = media.size.width;
    final screen = media.size.height;
    final scale = width / AppNight.width;
    final mood = ref.watch(gretEmoteProvider) ?? ref.watch(seaStateProvider).mood;
    final now = ref.watch(clockProvider)();
    _turnAtNextSwitch(now);
    final day = Theme.of(context).brightness == Brightness.light && !SeaTime.isNight(now);
    final night = day ? AppNight.day : AppNight.of(context);
    final line = widget.line;
    final curveDepth = AppNight.sheetCurve * scale;
    final curve = BorderRadius.vertical(top: Radius.elliptical(width / 2, curveDepth));
    // The sea takes the height the cards leave free, between these two (2026-12-05).
    // Room for two lines of Gret's speech under the header, even on a narrow phone. With larger
    // system text the header and the line grow, so Gret sinks instead of the line shrinking
    // (lead's review, 2026-12-05); a line longer than the room still shrinks to fit.
    final headerTop = AppSpacing.md - (day ? AppSpacing.sm : 0);
    final body = Theme.of(context).textTheme.bodyMedium?.fontSize ?? 14;
    final bigText = MediaQuery.textScalerOf(context).scale(body) >= body * AppNight.bigTextFrom;
    final sky =
        headerTop +
        _BandHeader.heightFor(context) +
        (day ? 2 * AppSpacing.sm : 0) +
        AppSpacing.sm +
        SpeechBubble.heightFor(context, bigText ? AppNight.bubbleLinesBig : AppNight.bubbleLines) +
        AppSpacing.xs;
    final drop = [
      AppNight.todayDrop,
      AppNight.todayMinGretTop / scale - AppNight.gretTop,
      sky / scale - AppNight.gretTop,
    ].reduce(math.max);
    final minTop = topInset + (AppNight.todayMinSheetTop + drop - AppNight.todayDrop) * scale;
    final maxTop = math.max(minTop, screen * AppNight.todaySeaShare);

    // Status bar icons to suit the sky (there is no AppBar to set them): dark by day.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (day ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
        statusBarColor: AppColors.transparent,
      ),
      child: SingleChildScrollView(
        child: _SeaAndSheet(
          screen: screen,
          minTop: minTop,
          maxTop: maxTop,
          overlap: curveDepth,
          // The band and the sky under the status bar.
          sea: TourKeys.mark(
            TourTarget.sea,
            Column(
              children: [
                Container(height: topInset, color: night.sky),
                Expanded(
                  child: SeaBand(
                    day: day,
                    fill: true,
                    drop: drop,
                    gretLeft: AppNight.todayGretLeft,
                    life: true,
                    floor: (waterTop, loop) => _SeaFloor(day: day, waterTop: waterTop, loop: loop),
                    gret: GretView(state: GretState.of(mood), onTap: widget.onGretTap),
                    overlay: CustomMultiChildLayout(
                      delegate: _SkyLayout(
                        headerInset: AppSpacing.lg - AppSpacing.xs - (day ? AppSpacing.sm : 0),
                        headerTop: headerTop,
                        gretTop: (AppNight.gretTop + drop) * scale,
                      ),
                      children: [
                        LayoutId(
                          id: _Sky.header,
                          // By day the white header needs navy glass under it.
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
                          LayoutId(
                            id: _Sky.bubble,
                            // A line too long for the room shrinks instead of covering anything.
                            child: FittedBox(
                              key: const ValueKey('today-gret-bubble'),
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.bottomCenter,
                              child: SizedBox(
                                width: AppNight.bubbleWidth * scale,
                                child: SpeechBubble(text: line),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          sheet: DecoratedBox(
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
                // A short page: the sheet still reaches the bottom of the screen.
                constraints: BoxConstraints(minHeight: screen - maxTop),
                child: SkyBackdrop(
                  child: Padding(
                    key: const ValueKey('today-sheet'),
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg - AppSpacing.xs,
                      AppSpacing.xl - 2,
                      AppSpacing.lg - AppSpacing.xs,
                      AppSpacing.md + bottomInset,
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gret's home on the sea floor (lead's choice, 2026-12-05): sand along the sheet's curve with
/// swaying kelp, and the two rock ledges of Gret's home (spec 021) at the sides with the
/// decorations placed in Góc của Gret; empty spots show a dashed ring. In a short sea the ledges
/// shrink to stay under the water, and a very short one shows the sand only. Tapping the home
/// opens Góc của Gret, where the decorations are bought and placed.
class _SeaFloor extends ConsumerWidget {
  const _SeaFloor({required this.day, required this.waterTop, required this.loop});

  final bool day;

  /// The water's top, in logical pixels from the band's top.
  final double waterTop;
  final Animation<double> loop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decor = ref.watch(gretLookProvider).decor;
    final night = day ? AppNight.day : AppNight.of(context);
    void open() => context.push(AppRoutes.gretCorner);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final floor = _FloorShape(
          width: width,
          height: constraints.maxHeight,
          curve: AppNight.sheetCurve * width / AppNight.width,
          sand: AppNight.floorSand * width / AppNight.width,
        );
        // As wide as in the focus scene, narrower when the water over its side is shallow.
        var ledge = GretHomeLedge.widthIn(width);
        final bottom = floor.ledgeBottom(ledge);
        final room = bottom - waterTop - AppSpacing.sm;
        ledge = math.min(ledge, room / (1 - GretHomeLedge.emptyTop) * GretHomeLedge.aspect);
        final showHome = ledge >= AppNight.homeMinWidth;
        final ledgeHeight = ledge / GretHomeLedge.aspect;
        final top = floor.ledgeBottom(ledge) - ledgeHeight;

        Widget ledgeAt({required bool right}) {
          Widget child = Pressable(
            key: ValueKey(right ? 'today-home-house' : 'today-home-left'),
            onTap: open,
            excludeFromSemantics: true,
            child: GretHomeLedge(right: right, width: ledge, decor: decor, showEmptySpots: false),
          );
          // Read once, on the house: the left ledge opens the same place.
          if (right) {
            child = Semantics(
              container: true,
              button: true,
              label: AppStrings.todayHome,
              onTap: open,
              child: child,
            );
          }
          return Positioned(
            left: right ? null : 0,
            right: right ? 0 : null,
            top: top,
            width: ledge,
            height: ledgeHeight,
            child: child,
          );
        }

        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _FloorPainter(
                        shape: floor,
                        waterTop: waterTop,
                        front: night.floor,
                        back: night.floorBack,
                        loop: loop,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (showHome) ...[ledgeAt(right: false), ledgeAt(right: true)],
          ],
        );
      },
    );
  }
}

/// The sea floor's shape on Hôm nay: the sheet's top edge is half an ellipse [curve] high whose
/// top meets the band's bottom minus [curve]; the sand lies [sand] thick over it.
class _FloorShape {
  const _FloorShape({
    required this.width,
    required this.height,
    required this.curve,
    required this.sand,
  });

  final double width;
  final double height;
  final double curve;
  final double sand;

  /// The sheet's top edge at [x].
  double edge(double x) {
    final t = (x - width / 2) / (width / 2);
    return height - curve * math.sqrt(math.max(0, 1 - t * t));
  }

  /// Where a ledge [ledge] wide at a side rests: in the sand over the edge under its middle.
  double ledgeBottom(double ledge) => edge(ledge / 2) - sand / 3;
}

class _FloorPainter extends CustomPainter {
  _FloorPainter({
    required this.shape,
    required this.waterTop,
    required this.front,
    required this.back,
    required this.loop,
  }) : super(repaint: loop);

  final _FloorShape shape;
  final double waterTop;
  final Color front;
  final Color back;
  final Animation<double> loop;

  // Kelp fronds like the home sea's (SeaPainter): x as a share of the width, height in sands, sway
  // phase, colour.
  static const _kelp = [
    (0.37, 2.6, 0.0, AppSea.seaweed),
    (0.43, 1.8, 1.3, AppSea.seaweedBack),
    (0.6, 2.2, 2.1, AppSea.seaweed),
  ];

  Path _mound(double thickness, double ripple, double turns, double phase) {
    final width = shape.width;
    final path = Path()..moveTo(0, shape.height);
    const steps = 32;
    for (var i = 0; i <= steps; i++) {
      final x = width * i / steps;
      final wave = math.sin((i / steps * turns + phase) * 2 * math.pi);
      path.lineTo(x, shape.edge(x) - shape.sand * (thickness + ripple * wave));
    }
    return path
      ..lineTo(width, shape.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, waterTop, size.width, size.height))
      ..drawPath(_mound(1.25, 0.2, 1.5, 0.1), Paint()..color = back)
      ..drawPath(_mound(0.75, 0.12, 2, 0.6), Paint()..color = front);
    // An S-shaped frond with a light stripe down its middle, swaying at the tip.
    final width = shape.sand * 0.3;
    for (final (share, tall, phase, colour) in _kelp) {
      final x = shape.width * share;
      final base = shape.edge(x) - shape.sand * 0.5;
      final height = shape.sand * tall;
      final sway = math.sin(loop.value * 4 * 2 * math.pi + phase) * width * 0.6;
      final frond = Path()
        ..moveTo(x, base)
        ..cubicTo(
          x - width * 1.6,
          base - height * 0.35,
          x + width * 1.6 + sway,
          base - height * 0.65,
          x + sway,
          base - height,
        );
      for (final (stroke, paint) in [(width, colour), (width * 0.25, AppSea.highlight)]) {
        canvas.drawPath(
          frond,
          Paint()
            ..color = paint
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = stroke,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FloorPainter old) =>
      old.shape.width != shape.width ||
      old.shape.height != shape.height ||
      old.waterTop != waterTop ||
      old.front != front ||
      old.back != back;
}

enum _Sky { header, bubble }

/// Hôm nay's sky (lead's request, 2026-12-05): the header at the top and Gret's line in the room
/// between the header and Gret, its tail resting on the top of Gret's frame (where a hat may be
/// drawn), so the line never covers Gret or the header.
class _SkyLayout extends MultiChildLayoutDelegate {
  _SkyLayout({required this.headerInset, required this.headerTop, required this.gretTop});

  /// The header's left and right margin.
  final double headerInset;
  final double headerTop;

  /// The top of Gret's frame on the band.
  final double gretTop;

  @override
  void performLayout(Size size) {
    final header = layoutChild(
      _Sky.header,
      BoxConstraints.tightFor(width: math.max(0, size.width - 2 * headerInset)),
    );
    positionChild(_Sky.header, Offset(headerInset, headerTop));
    if (!hasChild(_Sky.bubble)) return;
    final top = headerTop + header.height + AppSpacing.sm;
    final bubble = layoutChild(
      _Sky.bubble,
      BoxConstraints(maxWidth: size.width, maxHeight: math.max(0, gretTop - top)),
    );
    positionChild(_Sky.bubble, Offset((size.width - bubble.width) / 2, gretTop - bubble.height));
  }

  @override
  bool shouldRelayout(_SkyLayout oldDelegate) =>
      oldDelegate.headerInset != headerInset ||
      oldDelegate.headerTop != headerTop ||
      oldDelegate.gretTop != gretTop;
}

/// Hôm nay's page (lead's request, 2026-12-05): the sheet keeps its own height and the sea above it
/// takes what is left of the [screen], between [minTop] and [maxTop], so a short page shows more
/// sea instead of an empty sheet. The sea runs [overlap] under the sheet's round top. A tall page
/// starts the sheet at [minTop] and scrolls.
class _SeaAndSheet extends MultiChildRenderObjectWidget {
  _SeaAndSheet({
    required this.screen,
    required this.minTop,
    required this.maxTop,
    required this.overlap,
    required Widget sea,
    required Widget sheet,
  }) : super(children: [sea, sheet]);

  final double screen;
  final double minTop;
  final double maxTop;
  final double overlap;

  @override
  _RenderSeaAndSheet createRenderObject(BuildContext context) =>
      _RenderSeaAndSheet(screen, minTop, maxTop, overlap);

  @override
  void updateRenderObject(BuildContext context, _RenderSeaAndSheet renderObject) {
    renderObject
      ..screen = screen
      ..minTop = minTop
      ..maxTop = maxTop
      ..overlap = overlap;
  }
}

class _SeaAndSheetData extends ContainerBoxParentData<RenderBox> {}

class _RenderSeaAndSheet extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SeaAndSheetData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SeaAndSheetData> {
  _RenderSeaAndSheet(this._screen, this._minTop, this._maxTop, this._overlap);

  double _screen;
  set screen(double value) {
    if (value == _screen) return;
    _screen = value;
    markNeedsLayout();
  }

  double _minTop;
  set minTop(double value) {
    if (value == _minTop) return;
    _minTop = value;
    markNeedsLayout();
  }

  double _maxTop;
  set maxTop(double value) {
    if (value == _maxTop) return;
    _maxTop = value;
    markNeedsLayout();
  }

  double _overlap;
  set overlap(double value) {
    if (value == _overlap) return;
    _overlap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SeaAndSheetData) child.parentData = _SeaAndSheetData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final sea = firstChild!;
    final sheet = childAfter(sea)!;
    sheet.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    final top = math.max(_minTop, math.min(_maxTop, _screen - sheet.size.height));
    sea.layout(BoxConstraints.tightFor(width: width, height: top + _overlap));
    (sea.parentData! as _SeaAndSheetData).offset = Offset.zero;
    (sheet.parentData! as _SeaAndSheetData).offset = Offset(0, top);
    size = constraints.constrain(Size(width, top + sheet.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// The band's top row: the DisGret mark, the greeting with the student's name and one line of
/// today's numbers (a tap opens Tiến độ), then Góc của Gret (with the pearls) as a round glass
/// button on the sky, and Cài đặt beside it when signed in (Bạn bè has its place on the bar). The
/// numbers replaced the three stat cards (lead's request, 2026-12-05).
class _BandHeader extends ConsumerWidget {
  const _BandHeader({required this.day});

  /// On the day sky the greeting uses full white.
  final bool day;

  /// Between the greeting and the line of numbers.
  static const double _gap = 2;

  /// How tall the header is at the reader's text size (without the day sky's glass padding).
  static double heightFor(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style) => scaler.scale(style?.fontSize ?? 14) * (style?.height ?? 1.2);
    return math.max(AppToday.cornerButton, line(text.titleMedium) + _gap + line(text.bodySmall));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final name = ref.watch(profileProvider)?.displayName ?? '';
    final greeting = AppStrings.greetingFor(now, name);
    final streak = ref.watch(overallStreakProvider);
    final focus = ref.watch(todayFocusProvider);
    final soft = day ? AppColors.onNavy : AppColors.onNavySecondary;
    final small = theme.textTheme.bodySmall?.copyWith(color: soft);

    Widget stat(Key key, IconData icon, String text) => Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppToday.headerStatIcon, color: soft),
        const SizedBox(width: AppSpacing.xs - 1),
        Text(text, style: small),
      ],
    );
    final dot = Text('  ·  ', style: small);
    void openProgress() => context.go(AppRoutes.progress);

    return Row(
      children: [
        const DisGretMark(
          size: AppButton.icon + 2,
          ring: AppColors.darkAccent,
          mark: AppColors.white,
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: TourKeys.mark(
            TourTarget.clarity,
            Semantics(
              button: true,
              label: AppStrings.todayHeaderSemantics(
                greeting,
                streak,
                focus.minutes,
                focus.distractions,
              ),
              excludeSemantics: true,
              onTap: openProgress,
              child: Pressable(
                key: const ValueKey('today-stats'),
                onTap: openProgress,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: theme.textTheme.titleMedium?.copyWith(color: AppColors.onNavy),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: _gap),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          stat(
                            const ValueKey('today-stat-streak'),
                            AppIcons.streak,
                            '$streak ${AppStrings.unitDays}',
                          ),
                          dot,
                          stat(
                            const ValueKey('today-stat-focus'),
                            AppIcons.clock,
                            '${focus.minutes} ${AppStrings.unitMinutes}',
                          ),
                          dot,
                          stat(
                            const ValueKey('today-stat-away'),
                            AppIcons.phone,
                            '${focus.distractions} ${AppStrings.unitTimes}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const _CornerButton(),
        // Signed in, Bạn bè takes Cài đặt's place on the bar, so Cài đặt waits here (2026-12-06).
        if (ref.watch(myUidProvider) != null) ...[
          const SizedBox(width: AppSpacing.sm),
          TourKeys.mark(
            TourTarget.settings,
            RoundIconButton(
              icon: AppIcons.settings,
              tooltip: AppStrings.settings,
              variant: RoundIconVariant.onDark,
              size: AppToday.cornerButton,
              onPressed: () => context.push(AppRoutes.settings),
            ),
          ),
        ],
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
          size: AppToday.cornerButton,
          semanticsValue: AppStrings.cornerPearls(pearls),
          onPressed: () => context.push(AppRoutes.gretCorner),
        ),
        Positioned(
          top: -AppSpacing.xs,
          right: -AppSpacing.xs,
          // The button already reads the pearls.
          child: ExcludeSemantics(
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
    // run (spec 020): as the launch screen dives into the app, or at once if Hôm nay opens later
    // (after onboarding), not behind the launch screen where nobody sees it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(launchDoneProvider)) _greet();
    });
  }

  void _greet() => ref.read(gretEmoteProvider.notifier).greet(ref.read(clockProvider)());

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
    ref.listen<bool>(launchDoneProvider, (_, done) {
      if (done) _greet();
    });
    final isDemo = ref.watch(profileProvider)?.demoMode ?? false;
    final plan = widget.plan;

    return _TodayFrame(
      onGretTap: _talk,
      // Until tapped, Gret says what comes next and points at the hold button (2026-12-05).
      line: _line ?? _nextLine(plan),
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
          TourKeys.mark(TourTarget.todayTasks, _TodayCard(plan: plan)),
          const SizedBox(height: AppSpacing.md),
          const _PlaceRow(),
        ],
      ),
    );
  }

  /// Gret's line beside it on the band: the next habit, or that today is done or a rest day.
  static String? _nextLine(SessionPlan plan) {
    final habit = plan.habit;
    return switch (plan.state) {
      SessionPlanState.ready when habit != null => AppStrings.gretNextLine(
        habit.name.length > AppToday.bubbleNameMax
            ? '${habit.name.substring(0, AppToday.bubbleNameMax - 1)}…'
            : habit.name,
        plan.plannedMinutes,
      ),
      SessionPlanState.allDoneToday => AppStrings.gretAllDoneLine,
      SessionPlanState.restDay => AppStrings.gretRestDayLine,
      _ => null,
    };
  }
}

/// Hôm nay's one blue card (lead's request, 2026-12-05: "Tiến độ hôm nay" and "Thói quen hôm nay"
/// merged): a ring with n/m done, the title and what is left, "Đổi thói quen hoặc thời lượng" as an
/// icon, the goal, then one row per habit due today with the next one tagged "Tiếp theo" (spec 001:
/// goal, next habit and minutes stay visible). The hold-to-start button is in the middle of the tab
/// bar, the one way into a session (ADR-0002).
class _TodayCard extends ConsumerWidget {
  const _TodayCard({required this.plan});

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
    final goal = plan.goal;
    final next = plan.state == SessionPlanState.ready ? plan.habit : null;
    bool isNext(TodayTask task) => next != null && task.habit.id == next.id && !task.done;
    final nextListed = tasks.any(isNext);
    final white = theme.textTheme.bodyMedium?.copyWith(color: AppColors.onNavy);
    final caption = theme.textTheme.bodySmall?.copyWith(color: AppToday.cardCaption);
    // Done or a rest day: say so; otherwise how many are left.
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
              if (tasks.isNotEmpty) ...[
                _ProgressRing(done: done, total: tasks.length),
                const SizedBox(width: AppSpacing.sm + 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(switch (plan.state) {
                      SessionPlanState.allDoneToday => AppStrings.allDoneTitle,
                      SessionPlanState.restDay => AppStrings.restDayTitle,
                      _ => AppStrings.todayProgress,
                    }, style: theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy)),
                    if (status != null)
                      Text(status, style: white, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppStrings.changePlan,
                color: AppColors.onNavy,
                onPressed: () => showSessionPlanSheet(context),
                // Not ⇄: that one switches the study place below (lead's review, 2026-12-05).
                icon: const Icon(AppIcons.tune),
              ),
            ],
          ),
          if (goal != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(AppIcons.goal, size: AppSpacing.md, color: AppToday.cardCaption),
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
          // The next habit when it is not one of today's rows.
          if (next != null && !nextListed) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Text(AppStrings.nextLabel, style: caption),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    next.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(color: AppColors.onNavy),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  AppStrings.minutes(plan.plannedMinutes),
                  style: theme.textTheme.titleSmall?.copyWith(color: AppToday.nextText),
                ),
              ],
            ),
          ],
          if (tasks.isNotEmpty) const SizedBox(height: AppSpacing.sm + 4),
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _TaskRow(
              task: tasks[i],
              next: isNext(tasks[i]),
              minutes: isNext(tasks[i]) ? plan.plannedMinutes : tasks[i].habit.minMinutesPerDay,
            ),
          ],
        ],
      ),
    );
  }
}

/// n/m habits done today as a ring, read as "n/m đã xong".
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.todayTasksDone(done, total),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: AppToday.ring,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: total == 0 ? 0 : done / total,
              strokeWidth: AppToday.ringStroke,
              strokeCap: StrokeCap.round,
              color: AppToday.segmentDone,
              backgroundColor: AppToday.ringTrack,
              // The 2024 ring leaves a gap between the done arc and the track; padding and stroke
              // as the 2023 ring drew them, so it keeps its size. The flag is how Flutter opts in
              // until the 2024 look is its default: delete this line when Flutter removes it.
              // ignore: deprecated_member_use
              year2023: false,
              trackGap: AppToday.ringGap,
              padding: EdgeInsets.zero,
              strokeAlign: CircularProgressIndicator.strokeAlignCenter,
            ),
            Center(
              child: Text(
                '$done/$total',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.onNavy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where the next sessions happen, one glass row under the card: tapping switches between Gret's
/// sea and the café, kept for the next sessions (spec 006 FR-002).
class _PlaceRow extends ConsumerWidget {
  const _PlaceRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final inCafe = ref.watch(studyPlaceProvider) == StudyPlace.cafe;
    final place = AppStrings.studyAt(inCafe ? AppStrings.nextPlaceCafe : AppStrings.fieldPlaceSea);
    void switchPlace() =>
        ref.read(studyPlaceProvider.notifier).choose(inCafe ? StudyPlace.sea : StudyPlace.cafe);

    return Semantics(
      button: true,
      label: '$place. ${AppStrings.placeSwitchHint}',
      excludeSemantics: true,
      onTap: switchPlace,
      child: Pressable(
        key: const ValueKey('today-place-chip'),
        onTap: switchPlace,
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
                child: Icon(
                  inCafe ? AppIcons.cafe : AppIcons.sea,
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
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(AppStrings.placeSwitchHint, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(AppIcons.swapPlan, color: scheme.secondary),
            ],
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

/// One habit due today inside the blue card: icon tile, name with minutes, time and the round tick;
/// the next one has a "Tiếp theo" tag, a light outline and the minutes planned for the next session.
/// Tapping the row opens the habit; the tick is a checkbox of its own ([_Tick]).
class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.next, required this.minutes});

  final TodayTask task;
  final bool next;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = task.time;
    final name = theme.textTheme.titleSmall?.copyWith(
      color: AppColors.onNavy,
      decoration: task.done ? TextDecoration.lineThrough : null,
      decorationColor: AppColors.onNavy,
    );

    void open() => context.push(AppRoutes.habitDetail(task.habit.id));

    // The tap comes from the Semantics around the name side, so the tick stays its own control.
    return Pressable(
      onTap: open,
      excludeFromSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: AppToday.rowInCard,
          borderRadius: AppToday.rowInCardBorder,
          border: Border.all(
            color: next ? AppToday.segmentDone : AppColors.transparent,
            width: AppToday.nextOutline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              // Read as one button: "Tiếp theo: name, minutes, time, done or not" (lead's review).
              child: Semantics(
                button: true,
                label: AppStrings.taskRowSemantics(
                  name: task.habit.name,
                  planned: minutes,
                  time: time ?? AppStrings.ticketAnyTime,
                  done: task.done,
                  next: next,
                ),
                excludeSemantics: true,
                onTap: open,
                child: Padding(
                  // No end padding: the tick's 48 dp target keeps the circle off the edge.
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm + 2,
                    AppSpacing.sm,
                    0,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: AppToday.rowIcon,
                        height: AppToday.rowIcon,
                        decoration: const BoxDecoration(
                          color: AppToday.segmentTodo,
                          borderRadius: AppRadius.smallBorder,
                        ),
                        alignment: Alignment.center,
                        child: HabitIconView(
                          icon: task.habit.icon,
                          size: AppButton.iconGlyph,
                          color: AppColors.onNavy,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (next)
                              Container(
                                margin: const EdgeInsets.only(bottom: 2),
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2),
                                decoration: const BoxDecoration(
                                  color: AppToday.segmentDone,
                                  borderRadius: AppRadius.pillBorder,
                                ),
                                child: Text(
                                  AppStrings.nextTag,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppToday.tickDoneText,
                                  ),
                                ),
                              ),
                            // The name gives way to the minutes, which always show.
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    task.habit.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: name,
                                  ),
                                ),
                                Text(' · ', style: name),
                                Text(
                                  AppStrings.minutes(minutes),
                                  style: name?.copyWith(color: next ? AppToday.nextText : null),
                                ),
                              ],
                            ),
                            Text(
                              time ?? AppStrings.ticketAnyTime,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppToday.cardCaption,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _Tick(task: task),
          ],
        ),
      ),
    );
  }
}

/// The round tick, a checkbox (lead's choice, 2026-12-05): tapping marks the habit done for today
/// like the Thói quen tab (a tick counts the habit's minimum minutes, also for the sea) and offers
/// "Hoàn tác", which brings back what the day had (nothing, or a skipped or rest day); tapping a
/// ticked habit unticks it. A habit done by Focus minutes keeps its tick: unticking cannot erase
/// real study. Done: the bright cyan tick of the boards; not yet: an outlined circle.
class _Tick extends ConsumerWidget {
  const _Tick({required this.task});

  final TodayTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habit = task.habit;
    final done = task.done;
    final mark = HabitProgress.markLogOn(
      habit,
      ref.watch(todayProvider),
      ref.watch(habitLogsProvider),
    )?.source;
    final lockedByFocus = done && mark == null;
    final logs = ref.read(habitLogsProvider.notifier);

    Future<void> toggle() async {
      if (done) return logs.setDoneToday(habit, done: false);
      HapticFeedback.lightImpact();
      // 5.3 Bubbles rise from the tick: the small celebration of the Thói quen tab.
      BubbleBurst.showFrom(context);
      final messenger = ScaffoldMessenger.of(context);
      await logs.setDoneToday(habit, done: true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(AppStrings.taskTicked(habit.name)),
            action: SnackBarAction(
              label: AppStrings.undo,
              onPressed: () => mark == null
                  ? logs.setDoneToday(habit, done: false)
                  : logs.setMarkToday(habit, mark),
            ),
          ),
        );
    }

    final onTap = lockedByFocus ? null : toggle;
    return Semantics(
      key: ValueKey('today-tick-${habit.id}'),
      container: true,
      checked: done,
      label: AppStrings.taskTick(habit.name),
      hint: lockedByFocus ? AppStrings.tickFromFocus : null,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        excludeFromSemantics: true,
        child: SizedBox.square(
          dimension: AppToday.tickTarget,
          child: Center(
            child: Container(
              width: AppToday.tick,
              height: AppToday.tick,
              decoration: BoxDecoration(
                gradient: done ? const LinearGradient(colors: AppToday.tickDone) : null,
                shape: BoxShape.circle,
                border: done ? null : Border.all(color: AppColors.onNavySecondary, width: 2),
              ),
              child: done
                  ? const Icon(AppIcons.done, size: AppSpacing.md, color: AppToday.tickDoneText)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
