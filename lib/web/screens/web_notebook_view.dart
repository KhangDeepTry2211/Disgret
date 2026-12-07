// 5.4 Sổ theo dõi of the web (spec 038 T034, board WebNotebook): the month's habits by day, minutes
// of focus a day against a 60-minute goal, and the feeling after each session. Ticking a task on
// Trang chủ fills the grid by itself: it reads the same logs. Each chart has a table view.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/date_utils.dart';
import '../../l10n/web_core_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/term_providers.dart';
import '../../theme/web_theme.dart';
import '../data/web_notebook.dart';
import '../web_config.dart';
import '../widgets/web_controls.dart';
import '../widgets/web_line_chart.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class WebNotebookView extends ConsumerWidget {
  const WebNotebookView({required this.action, super.key});

  /// The segmented switch of Thống kê, shown at the right of the title.
  final Widget action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(ref.watch(todayProvider));
    final month = DateTime(today.year, today.month);
    final habits = ref.watch(habitsProvider);
    final logs = ref.watch(habitLogsProvider);
    final sessions = ref.watch(allSessionsProvider);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final rows = WebNotebook.rows(habits: habits, logs: logs, month: month, today: today);
    final minutes = WebNotebook.minutesPerDay(sessions, month);
    final feeling = WebNotebook.feelingPerDay(sessions, month);
    final leaves = WebNotebook.leavesPerDay(sessions, month);

    return WebPage(
      eyebrow: WebCore.notebookEyebrow(today.month),
      title: WebCore.notebookTitle,
      action: action,
      children: [
        _GridCard(rows: rows, month: month, today: today),
        const SizedBox(height: WebSpacing.gap),
        if (narrow) ...[
          _MinutesChart(minutes: minutes, month: month, today: today),
          const SizedBox(height: WebSpacing.gap),
          _FeelingChart(feeling: feeling, leaves: leaves, month: month, today: today),
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MinutesChart(minutes: minutes, month: month, today: today),
                ),
                const SizedBox(width: WebSpacing.gap + 2),
                Expanded(
                  child: _FeelingChart(
                    feeling: feeling,
                    leaves: leaves,
                    month: month,
                    today: today,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({required this.rows, required this.month, required this.today});

  final List<NotebookRow> rows;
  final DateTime month;
  final DateTime today;

  static const double _nameWidth = 230;
  static const double _doneWidth = 64;
  static const double _cell = 32;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final days = WebNotebook.daysIn(month);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;
    final todayIndex = today.year == month.year && today.month == month.month ? today.day : -1;

    Widget cellBox(Widget? child, {required bool isToday, double? width}) => Container(
      width: width ?? _cell,
      height: 33,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isToday ? p.blueTint : null,
        border: Border(left: BorderSide(color: p.rule.withValues(alpha: .6))),
      ),
      child: child,
    );

    Widget grid(double? cellWidth) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: _nameWidth,
              child: Text(WebCore.habitsDaily, style: WebType.display(22, color: p.ink)),
            ),
            for (var d = 1; d <= days; d++)
              cellWidth == null
                  ? Expanded(child: _head(d, d == todayIndex, p))
                  : SizedBox(width: cellWidth, child: _head(d, d == todayIndex, p)),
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
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.rule)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: _nameWidth,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      row.habit.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                    ),
                  ),
                ),
                for (var d = 1; d <= days; d++)
                  cellWidth == null
                      ? Expanded(
                          child: cellBox(
                            _mark(row.cells[d - 1], p),
                            isToday: d == todayIndex,
                            width: double.infinity,
                          ),
                        )
                      : SizedBox(
                          width: cellWidth,
                          child: cellBox(
                            _mark(row.cells[d - 1], p),
                            isToday: d == todayIndex,
                            width: cellWidth,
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

    return WebSheet(
      semanticLabel: WebCore.habitsDaily,
      padding: const EdgeInsets.fromLTRB(28, 24, 20, 20),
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
                  Text(WebCore.notebookEmptyBody, style: WebType.body(15, color: p.ink2)),
                ],
              ),
            )
          else if (narrow)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: _nameWidth + _doneWidth + days * _cell, child: grid(_cell)),
            )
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
            ],
          ),
        ],
      ),
    );
  }

  static Widget _head(int d, bool isToday, WebPalette p) => Container(
    height: 28,
    alignment: Alignment.center,
    color: isToday ? p.blueTint : null,
    child: Text(
      '$d',
      style: WebType.body(13, weight: isToday ? FontWeight.w700 : FontWeight.w500, color: p.ink),
    ),
  );

  static Widget? _mark(NotebookCell cell, WebPalette p) => switch (cell) {
    NotebookCell.done => Icon(Icons.check_rounded, size: 18, color: p.blue),
    NotebookCell.missed => Icon(Icons.close_rounded, size: 18, color: p.warn),
    NotebookCell.pending => Icon(Icons.radio_button_unchecked_rounded, size: 17, color: p.lamp),
    NotebookCell.none => null,
  };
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
  });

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
                else
                  _DataTable(headers: widget.headers, rows: widget.rows),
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
  const _MinutesChart({required this.minutes, required this.month, required this.today});

  final List<int> minutes;
  final DateTime month;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final reached = WebNotebook.goalDays(minutes, month, today);
    final upTo = today.year == month.year && today.month == month.month
        ? today.day
        : minutes.length;
    final values = <double?>[
      for (var d = 1; d <= minutes.length; d++) d <= upTo ? minutes[d - 1].toDouble() : null,
    ];
    final top = minutes.fold<int>(0, (m, v) => v > m ? v : m);
    final yMax = ((top > 120 ? top : 120) / 30).ceil() * 30.0;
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
        goal: webDailyGoalMinutes.toDouble(),
        goalLabel: WebCore.goalLabel,
        highlight: upTo - 1,
        highlightLabel: WebCore.untilNow(minutes[upTo - 1]),
      ),
    );
  }
}

class _FeelingChart extends StatelessWidget {
  const _FeelingChart({
    required this.feeling,
    required this.leaves,
    required this.month,
    required this.today,
  });

  final List<double?> feeling;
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
      rows: [
        for (var d = 1; d <= upTo; d++)
          if (feeling[d - 1] != null)
            ['$d/${month.month}', WebCore.feelingLabels[(feeling[d - 1]!.round() - 1).clamp(0, 4)]],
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
