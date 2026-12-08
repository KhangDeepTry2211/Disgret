// 5.4 Thống kê of the web (spec 038 T033, board WebStats): what Dizzy sees in the week or the
// term, four numbers, the golden-hours grid, minutes a day, what the student chose after a
// reminder, and sessions against the plan. The third segment is Sổ theo dõi. Every number comes
// from the saved sessions and habits (FR-011); anything on fewer than three sessions says
// "Chưa đủ dữ liệu" (FR-015).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../data/models/session.dart';
import '../../data/models/term.dart';
import '../../data/today_tasks.dart';
import '../../l10n/web_core_strings.dart';
import '../../l10n/web_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/focus_session_provider.dart';
import '../../providers/term_providers.dart';
import '../../services/time_format.dart';
import '../../theme/web_theme.dart';
import '../data/web_away_log.dart';
import '../data/web_dates.dart';
import '../data/web_stats.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../web_providers.dart';
import '../widgets/web_button.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';
import 'web_notebook_view.dart';
import 'web_plan_screen.dart' show webCurrentTerm;

class WebStatsScreen extends ConsumerStatefulWidget {
  const WebStatsScreen({this.notebook = false, super.key});

  /// The address is the one of Sổ theo dõi.
  final bool notebook;

  @override
  ConsumerState<WebStatsScreen> createState() => _WebStatsScreenState();
}

class _WebStatsScreenState extends ConsumerState<WebStatsScreen> {
  late int _window = ref.read(webStatsMemoryProvider).window;

  /// Keeps the switch (and the keyboard focus on it) when the page below it changes.
  final GlobalKey _segmentsKey = GlobalKey();

  /// Sổ theo dõi has its own address; the week and the term share the one of Thống kê.
  void _select(int i) {
    if (i == 2) {
      context.go(WebRoutes.notebook);
      return;
    }
    ref.read(webStatsMemoryProvider).window = i;
    setState(() => _window = i);
    if (widget.notebook) context.go(WebRoutes.stats);
  }

  @override
  Widget build(BuildContext context) {
    final segment = widget.notebook ? 2 : _window;
    final segments = WebSegmented(
      key: _segmentsKey,
      labels: WebCore.statsSegments,
      selected: segment,
      onSelect: _select,
      semanticLabel: WebCore.statsSegmentsLabel,
    );
    if (segment == 2) {
      return WebNotebookView(action: segments);
    }
    final today = ref.watch(todayProvider);
    final term = webCurrentTerm(ref.watch(termsProvider), today);
    final useTerm = segment == 1 && term != null;
    return WebPage(
      eyebrow: segment == 1 ? WebCore.statsEyebrowTerm : WebCore.statsEyebrowWeek,
      title: WebStrings.tabStats,
      action: segments,
      children: [
        if (segment == 1 && term == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              WebCore.termNone,
              style: WebType.body(14, color: WebPalette.of(context).ink2),
            ),
          ),
        _Body(term: useTerm ? term : null),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.term});

  final Term? term;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(todayProvider));
    final sessions = ref.watch(allSessionsProvider);
    final habits = ref.watch(habitsProvider);
    final logs = ref.watch(habitLogsProvider);
    final streak = ref.watch(overallStreakProvider);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final weekDays = WebDates.weekDays(today);
    final from = term == null ? weekDays.first : term!.start;
    final away = ref.watch(awayLogProvider)?.all() ?? const <AwayEntry>[];
    final now = WebWindowStats.of(sessions, from, today, away: away);
    // The window before this one, for "so với tuần trước".
    final span = today.difference(from).inDays + 1;
    // A week is compared with the same weekdays of last week, so Monday is not measured against a
    // whole week; a term with the same number of days before it.
    final back = term == null ? 7 : span;
    final prevFrom = DateTime(from.year, from.month, from.day - back);
    final prevTo = DateTime(prevFrom.year, prevFrom.month, prevFrom.day + span - 1);
    final prev = WebWindowStats.of(sessions, prevFrom, prevTo, away: away);

    final inWindow = [
      for (final s in sessions)
        if (!dateOnly(s.start).isBefore(dateOnly(from)) && !dateOnly(s.start).isAfter(today)) s,
    ];
    final tasksToday = TodayTasks.of(habits: habits, logs: logs, today: today);
    final done = tasksToday.where((t) => t.done).length;
    final remark = WebRemarks.of(inWindow);

    final heat = WebHeat.of(inWindow, weekDays, byWeekday: term != null);
    final cards = [
      _Stat(
        value: '${now.focusedMinutes}',
        unit: WebCore.unitMinutes,
        title: WebCore.statFocusTime,
        sub: _delta(now.focusedSeconds, prev.focusedSeconds, term == null),
      ),
      _Stat(
        value: now.realFocusShare == null ? null : '${(now.realFocusShare! * 100).round()}',
        unit: WebCore.unitPercent,
        title: WebCore.statRealFocus,
        sub: now.realFocusShare == null
            ? WebCore.notEnoughData
            : WebCore.statRealSub(now.focusedMinutes, now.totalMinutes),
      ),
      _Stat(
        value: now.awayPerHour == null ? null : WebDates.decimal(now.awayPerHour!),
        unit: WebCore.unitPerHour,
        title: WebCore.statLeaves,
        sub: now.awayPerHour == null
            ? WebCore.notEnoughData
            : prev.awayPerHour == null
            ? WebCore.statLeavesNoPrev
            : WebCore.statLeavesSub(
                double.parse((now.awayPerHour! - prev.awayPerHour!).toStringAsFixed(1)),
              ),
      ),
      _Stat(
        value: '$done/${tasksToday.length}',
        unit: WebCore.unitTasks,
        title: WebCore.statTicked,
        sub: WebCore.statStreak(streak),
      ),
    ];

    final termNow = term ?? webCurrentTerm(ref.watch(termsProvider), today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RemarkBanner(remark: remark),
        const SizedBox(height: 20),
        narrow
            ? Column(
                children: [
                  for (var i = 0; i < cards.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cards[i]),
                          const SizedBox(width: 16),
                          Expanded(child: cards[i + 1]),
                        ],
                      ),
                    ),
                ],
              )
            : IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const _VRule(),
                      Expanded(child: cards[i]),
                    ],
                  ],
                ),
              ),
        const SizedBox(height: 24),
        _Pair(
          narrow: narrow,
          left: _GoldenCard(heat: heat, days: weekDays, empty: inWindow.isEmpty),
          right: _BarsCard(sessions: sessions, today: today, term: term, weekDays: weekDays),
        ),
        const SizedBox(height: WebSpacing.gap),
        _Pair(
          narrow: narrow,
          left: _ChoicesCard(stats: now),
          right: _PlannedCard(term: termNow, sessions: sessions, today: today),
        ),
      ],
    );
  }

  static String _delta(int now, int prev, bool week) {
    if (prev <= 0) return WebCore.statNoPrev;
    final pct = ((now - prev) / prev * 100).round();
    if (pct == 0) return WebCore.statSame;
    return pct > 0 ? WebCore.statUp(pct) : WebCore.statDown(-pct);
  }
}

class _Pair extends StatelessWidget {
  const _Pair({required this.left, required this.right, required this.narrow});

  final Widget left;
  final Widget right;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    if (narrow) {
      return Column(
        children: [
          left,
          const SizedBox(height: WebSpacing.gap),
          right,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: WebSpacing.gap + 2),
          Expanded(child: right),
        ],
      ),
    );
  }
}

class _VRule extends StatelessWidget {
  const _VRule();

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Container(width: 1, margin: const EdgeInsets.symmetric(horizontal: 28), color: p.rule);
  }
}

class _RemarkBanner extends StatelessWidget {
  const _RemarkBanner({required this.remark});

  final WebRemark remark;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      label: '${WebCore.remarkLabel}: ${remark.title}. ${remark.body}',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(WebRadius.sheet),
            gradient: LinearGradient(colors: [p.night, p.night2]),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              // Side by side the words need room beside Dizzy and the button; else they stack.
              final narrow = box.maxWidth < 640;
              final dizzy = DizzyView(
                expression: remark.enough ? DizzyExpression.annoyed : DizzyExpression.calm,
                size: narrow ? 88 : 110,
              );
              final words = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    WebCore.remarkLabel,
                    style: WebType.body(14, color: p.onNight.withValues(alpha: .8)),
                  ),
                  const SizedBox(height: 4),
                  Text(remark.title, style: WebType.display(narrow ? 24 : 32, color: p.onNight)),
                  const SizedBox(height: 6),
                  Text(
                    remark.body,
                    style: WebType.body(16, color: p.onNight.withValues(alpha: .9)),
                  ),
                ],
              );
              final action = remark.enough
                  ? WebButton(
                      label: WebCore.remarkAction,
                      kind: WebButtonKind.accent,
                      onPressed: () => context.go(WebRoutes.plan),
                    )
                  : null;
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: narrow ? 20 : 32, vertical: 24),
                child: narrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          dizzy,
                          const SizedBox(height: 12),
                          words,
                          if (action != null) ...[const SizedBox(height: 16), action],
                        ],
                      )
                    : Row(
                        children: [
                          dizzy,
                          const SizedBox(width: 28),
                          Expanded(child: words),
                          ?action,
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.unit, required this.title, required this.sub});

  final String? value;
  final String unit;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      label: '$title: ${value == null ? WebCore.notEnoughData : '$value $unit'}. $sub',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    value ?? '—',
                    style: WebType.numbers(60, color: value == null ? p.ink2 : p.ink),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    unit,
                    style: WebType.body(16, weight: FontWeight.w500, color: p.ink2),
                  ),
                ],
              ],
            ),
            Text(
              title,
              style: WebType.body(17, weight: FontWeight.w700, color: p.ink),
            ),
            const SizedBox(height: 2),
            Text(sub, style: WebType.body(14, color: p.ink2)),
          ],
        ),
      ),
    );
  }
}

class _GoldenCard extends StatelessWidget {
  const _GoldenCard({required this.heat, required this.days, required this.empty});

  final WebHeat heat;
  final List<DateTime> days;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final best = heat.isEmpty
        ? null
        : '${webSlotWord(heat.bestSlot!)} ${WebDates.longWeekdays[heat.bestDay!.weekday - 1].replaceFirst('Thứ ', 'thứ ').replaceFirst('Chủ nhật', 'Chủ nhật')}';
    return WebSheet(
      semanticLabel: WebCore.goldenTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WebCore.goldenTitle, style: WebType.display(24, color: p.ink)),
          const SizedBox(height: 4),
          Text(
            best == null ? WebCore.goldenEmpty : WebCore.goldenSub(best),
            style: WebType.body(14, color: p.ink2),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const SizedBox(width: 56),
              for (final d in days)
                Expanded(
                  child: Center(
                    child: Text(WebDates.shortWeekday(d), style: WebType.body(13, color: p.ink2)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < webSlots.length; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(webSlotLabel(webSlots[r]), style: WebType.body(13, color: p.ink2)),
                  ),
                  for (var c = 0; c < days.length; c++)
                    Expanded(
                      child: Semantics(
                        label:
                            '${webSlotLabel(webSlots[r])} ${WebDates.shortWeekday(days[c])}: ${_levelWord(heat.levels[r][c])}',
                        child: Container(
                          height: 36,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: heat.levels[r][c] == 0 ? p.heat[0] : p.heat[heat.levels[r][c]],
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _levelWord(int level) => switch (level) {
    0 => 'chưa học',
    1 => 'học ít',
    2 => 'học khá',
    _ => 'học nhiều',
  };
}

class _BarsCard extends StatelessWidget {
  const _BarsCard({
    required this.sessions,
    required this.today,
    required this.term,
    required this.weekDays,
  });

  final List<Session> sessions;
  final DateTime today;
  final Term? term;
  final List<DateTime> weekDays;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final bars = term == null
        ? [
            for (final (i, m) in webMinutesPerDay(sessions, weekDays).indexed)
              (
                label: WebDates.shortWeekday(weekDays[i]),
                minutes: m,
                full: WebDates.longWeekdays[weekDays[i].weekday - 1],
              ),
          ]
        : [
            for (final w in webMinutesPerWeek(sessions, term!.start, today))
              (
                label: WebDates.dayMonth(w.start),
                minutes: w.minutes,
                full: 'Tuần từ ${WebDates.dayMonth(w.start)}',
              ),
          ];
    final max = bars.fold<int>(0, (m, b) => b.minutes > m ? b.minutes : m);
    final best = max == 0 ? null : bars.firstWhere((b) => b.minutes == max);
    final title = term == null ? WebCore.barsTitleWeek : WebCore.barsTitleTerm;
    return WebSheet(
      semanticLabel: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WebType.display(24, color: p.ink)),
          const SizedBox(height: 4),
          Text(
            best == null
                ? WebCore.goldenEmpty
                : term == null
                ? WebCore.barsBest(best.full)
                : WebCore.barsBestWeek(best.full.toLowerCase()),
            style: WebType.body(14, color: p.ink2),
          ),
          const SizedBox(height: 18),
          _BarStrip(
            count: bars.length,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final b in bars)
                  Expanded(
                    child: Semantics(
                      label: '${b.full}: ${b.minutes} phút',
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${b.minutes}',
                                style: WebType.body(13, weight: FontWeight.w700, color: p.ink),
                              ),
                              const SizedBox(height: 4),
                              // Gives way when a scrollbar takes part of the height.
                              Flexible(
                                child: Container(
                                  height: max == 0 ? 4 : (b.minutes / max * 140).clamp(4.0, 140.0),
                                  decoration: BoxDecoration(
                                    color: b.minutes == max && max > 0 ? p.lamp : p.heat[2],
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(b.label, style: WebType.body(12, color: p.ink2)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The bars share the width while each keeps room for its number and date; a long term on a narrow
/// card scrolls sideways instead, and opens at the latest week.
class _BarStrip extends StatefulWidget {
  const _BarStrip({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<_BarStrip> createState() => _BarStripState();
}

class _BarStripState extends State<_BarStrip> {
  static const double _slot = 48;
  static const double _height = 200;

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // The fixed height is outside the LayoutBuilder: beside another card the row asks for heights,
  // which a LayoutBuilder cannot answer.
  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: LayoutBuilder(
      builder: (context, box) {
        final width = widget.count * _slot;
        if (width <= box.maxWidth) return widget.child;
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            key: const ValueKey('stats-bars'),
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: const EdgeInsets.only(bottom: 14),
            child: SizedBox(width: width, height: _height - 14, child: widget.child),
          ),
        );
      },
    ),
  );
}

class _ChoicesCard extends StatelessWidget {
  const _ChoicesCard({required this.stats});

  final WebWindowStats stats;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final rows = [
      (WebCore.choiceStudy, stats.chose(AwayAction.study)),
      (WebCore.choiceReel, stats.chose(AwayAction.reel)),
    ];
    final total = rows.fold(0, (sum, row) => sum + row.$2);
    final average = stats.averageAway;
    return WebSheet(
      semanticLabel: WebCore.choicesTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WebCore.choicesTitle, style: WebType.display(24, color: p.ink)),
          const SizedBox(height: 14),
          if (total == 0)
            Text(WebCore.choicesEmpty, style: WebType.body(15, color: p.ink2))
          else ...[
            for (final (label, n) in rows)
              _Meter(label: label, text: WebCore.times(n), value: n / total),
            if (average != null)
              Text(
                WebCore.choicesAvg(formatSpoken(average)),
                style: WebType.body(14, color: p.ink2),
              ),
          ],
        ],
      ),
    );
  }
}

class _PlannedCard extends StatelessWidget {
  const _PlannedCard({required this.term, required this.sessions, required this.today});

  final Term? term;
  final List<Session> sessions;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final t = term;
    final start = WebDates.weekStart(today);
    return WebSheet(
      semanticLabel: WebCore.plannedTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(WebCore.plannedTitle, style: WebType.display(24, color: p.ink)),
          const SizedBox(height: 14),
          if (t == null || t.subjects.isEmpty)
            Text(WebCore.plannedEmpty, style: WebType.body(15, color: p.ink2))
          else ...[
            for (final s in t.subjects)
              Builder(
                builder: (context) {
                  final w = webSubjectWeek(
                    sessions,
                    habitId: s.habitId,
                    daysPerWeek: s.daysPerWeek,
                    minutesPerDay: s.minutesPerDay,
                    weekStart: start,
                  );
                  return _Meter(
                    label: s.name,
                    text: WebCore.sessionsOf(w.done, w.planned),
                    value: w.planned == 0 ? 0 : w.done / w.planned,
                  );
                },
              ),
            Text(WebCore.plannedFoot, style: WebType.body(14, color: p.ink2)),
          ],
        ],
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({required this.label, required this.text, required this.value});

  final String label;
  final String text;
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        container: true,
        label: '$label: $text',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: WebType.body(16, weight: FontWeight.w600, color: p.ink),
                    ),
                  ),
                  Text(text, style: WebType.body(15, color: p.ink2)),
                ],
              ),
              const SizedBox(height: 6),
              WebProgressBar(value: value),
            ],
          ),
        ),
      ),
    );
  }
}
