// 5.4 Sổ theo dõi of the web (spec 038 T034, board WebNotebook): a month's habits by day, minutes
// of focus a day against the student's goal, and the feeling after each session. Ticking a task on
// Trang chủ fills the grid by itself: it reads the same logs. Today and yesterday can also be
// ticked here. Earlier months are one step away. Each chart has a table view.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/daily_goal.dart';
import '../../data/date_utils.dart';
import '../../data/models/habit_log.dart';
import '../../l10n/web_core_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../theme/web_theme.dart';
import '../data/web_notebook.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_line_chart.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';

class WebNotebookView extends ConsumerStatefulWidget {
  const WebNotebookView({required this.action, super.key});

  /// The segmented switch of Thống kê, shown at the right of the title.
  final Widget action;

  @override
  ConsumerState<WebNotebookView> createState() => _WebNotebookViewState();
}

class _WebNotebookViewState extends ConsumerState<WebNotebookView> {
  /// Months before the current one.
  int _back = 0;
  int _maxBack = 0;

  final FocusNode _previous = FocusNode(debugLabel: 'previous month');
  final FocusNode _next = FocusNode(debugLabel: 'next month');

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _previous.dispose();
    _next.dispose();
    super.dispose();
  }

  /// The left and right arrows change the month wherever the keyboard is on this page, except
  /// while typing or under a dialog.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => 1,
      LogicalKeyboardKey.arrowRight => -1,
      _ => 0,
    };
    final keys = HardwareKeyboard.instance;
    // Alt and the arrows are the browser's back and forward.
    if (step == 0 || keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed) return false;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorWidgetOfExactType<EditableText>() != null) return false;
    if (Navigator.of(context, rootNavigator: true).canPop()) return false;
    return _go(step);
  }

  /// Moves [step] months back (negative: forward); false at either end.
  bool _go(int step) {
    final next = (_back + step).clamp(0, _maxBack);
    if (next == _back) return false;
    // A button that is about to be disabled hands the keyboard to the other one.
    if (next == 0 && _next.hasFocus) _previous.requestFocus();
    if (next == _maxBack && _previous.hasFocus) _next.requestFocus();
    setState(() => _back = next);
    return true;
  }

  void _toggle(NotebookRow row, DateTime day) {
    final logs = ref.read(habitLogsProvider.notifier);
    if (row.cells[day.day - 1] == NotebookCell.done) {
      logs.clearMarksOn(row.habit, day);
    } else {
      logs.setMarkOn(row.habit, day, HabitLogSource.manual);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(ref.watch(todayProvider));
    final habits = ref.watch(habitsProvider);
    final logs = ref.watch(habitLogsProvider);
    final sessions = ref.watch(allSessionsProvider);
    final goal = ref.watch(dailyMinutesProvider) ?? defaultDailyMinutes;
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final first = WebNotebook.firstMonth(
      habits: habits,
      logs: logs,
      sessions: sessions,
      today: today,
    );
    _maxBack = (today.year - first.year) * 12 + today.month - first.month;
    final back = _back.clamp(0, _maxBack);
    final month = DateTime(today.year, today.month - back);

    final rows = WebNotebook.rows(habits: habits, logs: logs, month: month, today: today);
    final minutes = _MinutesChart(
      minutes: WebNotebook.minutesPerDay(sessions, month),
      month: month,
      today: today,
      goal: goal,
    );
    final feeling = _FeelingChart(
      feeling: WebNotebook.feelingPerDay(sessions, month),
      sessions: WebNotebook.sessionsPerDay(sessions, month),
      leaves: WebNotebook.leavesPerDay(sessions, month),
      month: month,
      today: today,
    );

    return WebPage(
      eyebrow: back == 0
          ? WebCore.notebookEyebrow(month.month)
          : WebCore.notebookMonth(month.month, month.year),
      title: WebCore.notebookTitle,
      action: widget.action,
      children: [
        _MonthStepper(
          month: month,
          previousFocus: _previous,
          nextFocus: _next,
          onPrevious: back < _maxBack ? () => _go(1) : null,
          onNext: back > 0 ? () => _go(-1) : null,
        ),
        const SizedBox(height: 12),
        _GridCard(rows: rows, month: month, today: today, onToggle: _toggle, emptyPast: back > 0),
        const SizedBox(height: WebSpacing.gap),
        if (narrow) ...[
          minutes,
          const SizedBox(height: WebSpacing.gap),
          feeling,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: minutes),
                const SizedBox(width: WebSpacing.gap + 2),
                Expanded(child: feeling),
              ],
            ),
          ),
      ],
    );
  }
}

class _MonthStepper extends StatelessWidget {
  const _MonthStepper({
    required this.month,
    required this.previousFocus,
    required this.nextFocus,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final FocusNode previousFocus;
  final FocusNode nextFocus;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        WebButton(
          label: WebCore.monthPrevious,
          semanticLabel: WebCore.monthPreviousLabel,
          icon: Icons.chevron_left_rounded,
          kind: WebButtonKind.outline,
          height: 40,
          focusNode: previousFocus,
          onPressed: onPrevious,
        ),
        Semantics(
          liveRegion: true,
          child: SizedBox(
            width: 140,
            child: Text(
              WebCore.notebookMonth(month.month, month.year),
              textAlign: TextAlign.center,
              style: WebType.body(16, weight: FontWeight.w700, color: p.ink),
            ),
          ),
        ),
        WebButton(
          label: WebCore.monthNext,
          semanticLabel: WebCore.monthNextLabel,
          icon: Icons.chevron_right_rounded,
          kind: WebButtonKind.outline,
          height: 40,
          focusNode: nextFocus,
          onPressed: onNext,
        ),
        Text(WebCore.monthKeys, style: WebType.body(14, color: p.ink2)),
      ],
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({
    required this.rows,
    required this.month,
    required this.today,
    required this.onToggle,
    required this.emptyPast,
  });

  final List<NotebookRow> rows;
  final DateTime month;
  final DateTime today;
  final void Function(NotebookRow row, DateTime day) onToggle;
  final bool emptyPast;

  static const double _nameWidth = 230;
  static const double _doneWidth = 64;
  static const double _cell = 32;
  static const double _headHeight = 28;

  /// A day cell and the rule above it.
  static const double _rowHeight = 34;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final days = WebNotebook.daysIn(month);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final todayIndex = today.year == month.year && today.month == month.month ? today.day : -1;
    // Only when a day on this page takes ticks.
    final canTick = [for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d)]
        .any((day) => WebNotebook.canTickDay(day, today));

    Widget name(String text) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
      ),
    );
    final rule = BoxDecoration(
      border: Border(top: BorderSide(color: p.rule)),
    );

    // Without [names] the habit column is drawn apart, where it does not scroll.
    Widget grid(double? cellWidth, {bool names = true}) {
      Widget column(Widget child) =>
          cellWidth == null ? Expanded(child: child) : SizedBox(width: cellWidth, child: child);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (names)
                SizedBox(
                  width: _nameWidth,
                  child: Text(WebCore.habitsDaily, style: WebType.display(22, color: p.ink)),
                ),
              for (var d = 1; d <= days; d++) column(_head(d, d == todayIndex, p)),
              SizedBox(
                width: _doneWidth,
                child: Center(
                  child: Text(WebCore.doneColumn, style: WebType.body(13, color: p.ink2)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final row in rows)
            Container(
              key: ValueKey(row.habit.id),
              decoration: rule,
              child: Row(
                children: [
                  if (names) SizedBox(width: _nameWidth, child: name(row.habit.name)),
                  for (var d = 1; d <= days; d++)
                    column(
                      _DayCell(
                        key: ValueKey('${row.habit.id}-${month.month}-$d'),
                        row: row,
                        day: DateTime(month.year, month.month, d),
                        today: today,
                        onToggle: onToggle,
                      ),
                    ),
                  SizedBox(
                    width: _doneWidth,
                    child: Center(
                      child: Text(
                        '${row.done}/${row.of}',
                        style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    Widget scrolling() => LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final names = (width * .36).clamp(96.0, _nameWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(WebCore.habitsDaily, style: WebType.display(20, color: p.ink)),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  key: const ValueKey('notebook-names'),
                  width: names,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: _headHeight + 6),
                      for (final row in rows)
                        Container(
                          height: _rowHeight,
                          width: names,
                          alignment: Alignment.centerLeft,
                          decoration: rule,
                          // The whole name, when it is cut short.
                          child: Tooltip(message: row.habit.name, child: name(row.habit.name)),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _ScrollingDays(
                    // A month opens at its own place.
                    key: ValueKey(month),
                    // Today's column at the right edge, with the next day beside it.
                    showUpTo: todayIndex < 0 ? 0 : (todayIndex + 1) * _cell,
                    viewport: width - names,
                    width: days * _cell + _doneWidth,
                    child: grid(_cell, names: false),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    return WebSheet(
      semanticLabel: WebCore.habitsDaily,
      padding: narrow
          ? const EdgeInsets.fromLTRB(16, 20, 12, 16)
          : const EdgeInsets.fromLTRB(28, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(WebCore.notebookEmptyTitle, style: WebType.display(22, color: p.ink)),
                  const SizedBox(height: 4),
                  Text(
                    emptyPast ? WebCore.monthEmpty : WebCore.notebookEmptyBody,
                    style: WebType.body(15, color: p.ink2),
                  ),
                ],
              ),
            )
          else if (narrow)
            scrolling()
          else
            grid(null),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _Legend(icon: Icons.check_rounded, color: p.blue, label: WebCore.legendDone),
              _Legend(icon: Icons.close_rounded, color: p.warn, label: WebCore.legendMissed),
              _Legend(
                icon: Icons.radio_button_unchecked_rounded,
                color: p.lamp,
                label: WebCore.legendToday,
              ),
              _Legend(icon: Icons.ac_unit_rounded, color: p.ink2, label: WebCore.legendRest),
              if (canTick && rows.isNotEmpty)
                Text(WebCore.tickHint, style: WebType.body(14, color: p.ink2)),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _head(int d, bool isToday, WebPalette p) => Container(
    height: _headHeight,
    alignment: Alignment.center,
    color: isToday ? p.blueTint : null,
    child: Text(
      '$d',
      style: WebType.body(13, weight: isToday ? FontWeight.w700 : FontWeight.w500, color: p.ink),
    ),
  );
}

/// The days of the grid in a narrow window. They open scrolled so that [showUpTo] is in view, and
/// keep a scrollbar, because a mouse cannot drag them.
class _ScrollingDays extends StatefulWidget {
  const _ScrollingDays({
    required this.showUpTo,
    required this.viewport,
    required this.width,
    required this.child,
    super.key,
  });

  final double showUpTo;
  final double viewport;
  final double width;
  final Widget child;

  @override
  State<_ScrollingDays> createState() => _ScrollingDaysState();
}

class _ScrollingDaysState extends State<_ScrollingDays> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: (widget.showUpTo - widget.viewport).clamp(
      0.0,
      math.max(0.0, widget.width - widget.viewport),
    ),
    // Where an earlier visit was left does not move today out of view.
    keepScrollOffset: false,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    thumbVisibility: true,
    child: SingleChildScrollView(
      key: const ValueKey('notebook-days'),
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(width: widget.width, child: widget.child),
    ),
  );
}

/// One habit on one day: a button for today and yesterday, otherwise a mark with the reason it
/// cannot be changed.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.row,
    required this.day,
    required this.today,
    required this.onToggle,
    super.key,
  });

  final NotebookRow row;
  final DateTime day;
  final DateTime today;
  final void Function(NotebookRow row, DateTime day) onToggle;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final cell = row.cells[day.day - 1];
    final future = day.isAfter(today);
    final recent = WebNotebook.canTickDay(day, today);
    final byFocus = row.focusDone.contains(day.day);
    final tickable = recent && cell != NotebookCell.none && cell != NotebookCell.rest && !byFocus;
    final locked = future
        ? null
        : !recent
        ? WebCore.lockedOld
        : cell == NotebookCell.rest
        ? WebCore.lockedRest
        : byFocus
        ? WebCore.lockedFocus
        : null;
    final (mark, word) = switch (cell) {
      NotebookCell.done => (Icon(Icons.check_rounded, size: 18, color: p.blue), WebCore.cellDone),
      NotebookCell.missed => (
        Icon(Icons.close_rounded, size: 18, color: p.warn),
        WebCore.cellMissed,
      ),
      NotebookCell.pending => (
        Icon(Icons.radio_button_unchecked_rounded, size: 17, color: p.lamp),
        WebCore.cellPending,
      ),
      NotebookCell.rest => (Icon(Icons.ac_unit_rounded, size: 16, color: p.ink2), WebCore.cellRest),
      NotebookCell.none => (null, WebCore.cellNone),
    };
    final label = WebCore.cell(row.habit.name, '${day.day}/${day.month}', word);

    Widget box({bool hovered = false}) => Container(
      height: 33,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hovered || day == today ? p.blueTint : null,
        border: Border(left: BorderSide(color: p.rule.withValues(alpha: .6))),
      ),
      child: mark,
    );

    if (tickable) {
      return WebPressable(
        semanticLabel: label,
        selected: cell == NotebookCell.done,
        radius: 6,
        onTap: () => onToggle(row, day),
        // An outline under the pointer tells it apart from the read-only cells.
        builder: (context, hovered) => DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: hovered ? Border.all(color: p.blue, width: 1.4) : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: box(hovered: hovered),
        ),
      );
    }
    if (future) return box();
    // Its own node, so a screen reader does not run the days of a row together.
    final still = Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(child: box()),
    );
    if (locked == null) return still;
    return Tooltip(message: locked, waitDuration: const Duration(milliseconds: 300), child: still);
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.icon, required this.color, required this.label});

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(label, style: WebType.body(14, color: p.ink2)),
      ],
    );
  }
}

/// A card with a title, a line under it, and a chart that can switch to a table.
class _ChartCard extends StatefulWidget {
  const _ChartCard({
    required this.title,
    required this.sub,
    required this.chart,
    required this.headers,
    required this.rows,
    required this.empty,
    this.tableNote,
  });

  /// A line above the table about what the chart leaves out.
  final String? tableNote;
  final String title;
  final String sub;
  final Widget chart;
  final List<String> headers;
  final List<List<String>> rows;
  final bool empty;

  @override
  State<_ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<_ChartCard> {
  int _view = 0;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebSheet(
      semanticLabel: widget.title,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WebRadius.sheet),
        child: CustomPaint(
          painter: _GraphPaper(p.rule.withValues(alpha: .5)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.title, style: WebType.display(24, color: p.ink)),
                    ),
                    WebSegmented(
                      labels: const [WebCore.viewChart, WebCore.viewTable],
                      selected: _view,
                      onSelect: (i) => setState(() => _view = i),
                      semanticLabel: widget.title,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(widget.sub, style: WebType.body(14, color: p.ink2)),
                const SizedBox(height: 12),
                if (widget.empty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(WebCore.chartEmpty, style: WebType.body(15, color: p.ink2)),
                  )
                else if (_view == 0)
                  widget.chart
                else ...[
                  if (widget.tableNote != null) ...[
                    Text(widget.tableNote!, style: WebType.body(14, color: p.ink2)),
                    const SizedBox(height: 6),
                  ],
                  _DataTable(headers: widget.headers, rows: widget.rows),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The squared paper behind the two charts of the board.
class _GraphPaper extends CustomPainter {
  const _GraphPaper(this.color);

  final Color color;

  static const double _step = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = _step; x < size.width; x += _step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = _step; y < size.height; y += _step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_GraphPaper oldDelegate) => oldDelegate.color != color;
}

class _DataTable extends StatelessWidget {
  const _DataTable({required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return SizedBox(
      height: 260,
      child: SingleChildScrollView(
        child: Table(
          border: TableBorder(horizontalInside: BorderSide(color: p.rule)),
          children: [
            TableRow(
              children: [
                for (final h in headers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      h,
                      style: WebType.body(13, weight: FontWeight.w700, color: p.ink2),
                    ),
                  ),
              ],
            ),
            for (final r in rows)
              TableRow(
                children: [
                  for (final c in r)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(c, style: WebType.body(14, color: p.ink)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MinutesChart extends StatelessWidget {
  const _MinutesChart({
    required this.minutes,
    required this.month,
    required this.today,
    required this.goal,
  });

  final List<int> minutes;
  final DateTime month;
  final DateTime today;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final reached = WebNotebook.goalDays(minutes, month, today, goal: goal);
    final current = today.year == month.year && today.month == month.month;
    final upTo = current ? today.day : minutes.length;
    final values = <double?>[
      for (var d = 1; d <= minutes.length; d++) d <= upTo ? minutes[d - 1].toDouble() : null,
    ];
    var peak = 0;
    for (var i = 1; i < upTo; i++) {
      if (minutes[i] > minutes[peak]) peak = i;
    }
    final top = [minutes[peak], goal, 120].reduce((a, b) => a > b ? a : b);
    final yMax = (top / 30).ceil() * 30.0;
    final has = minutes.any((m) => m > 0);
    return _ChartCard(
      title: WebCore.minutesChartTitle,
      sub: WebCore.minutesChartSub(month.month, reached, upTo),
      empty: !has,
      headers: const [WebCore.tableDay, WebCore.tableMinutes],
      rows: [
        for (var d = 1; d <= upTo; d++) ['$d/${month.month}', '${minutes[d - 1]}'],
      ],
      chart: WebLineChart(
        values: values,
        yMax: yMax,
        yTicks: [for (var v = 0.0; v <= yMax; v += 30) v],
        goal: goal.toDouble(),
        goalLabel: WebCore.goalLabel(goal),
        highlight: current ? upTo - 1 : null,
        highlightLabel: current ? WebCore.untilNow(minutes[upTo - 1]) : null,
        // Today already says its own number.
        peak: has && !(current && peak == upTo - 1) ? peak : null,
        peakLabel: '${minutes[peak]}',
      ),
    );
  }
}

class _FeelingChart extends StatelessWidget {
  const _FeelingChart({
    required this.feeling,
    required this.sessions,
    required this.leaves,
    required this.month,
    required this.today,
  });

  final List<double?> feeling;
  final List<int> sessions;
  final List<int> leaves;
  final DateTime month;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    int? lowest;
    for (var i = 0; i < feeling.length; i++) {
      final v = feeling[i];
      if (v != null && (lowest == null || v < feeling[lowest]!)) lowest = i;
    }
    final note = lowest != null && leaves[lowest] > 0 ? WebCore.leftTimes(leaves[lowest]) : null;
    final upTo = today.year == month.year && today.month == month.month
        ? today.day
        : feeling.length;
    return _ChartCard(
      title: WebCore.feelingChartTitle,
      sub: WebCore.feelingChartSub,
      empty: feeling.every((v) => v == null),
      headers: const [WebCore.tableDay, WebCore.tableFeeling],
      tableNote: WebCore.feelingGaps,
      // Every day, so a gap in the line has its reason.
      rows: [
        for (var d = 1; d <= upTo; d++)
          [
            '$d/${month.month}',
            feeling[d - 1] != null
                ? WebCore.feelingLabels[(feeling[d - 1]!.round() - 1).clamp(0, 4)]
                : sessions[d - 1] == 0
                ? WebCore.noSession
                : WebCore.noRating,
          ],
      ],
      chart: WebLineChart(
        values: feeling,
        yMax: 5.5,
        yTicks: const [1, 2, 3, 4, 5],
        yLabels: WebCore.feelingLabels,
        highlight: note == null ? null : lowest,
        highlightLabel: note,
      ),
    );
  }
}
