// 5.4 A small line chart for Sổ theo dõi (spec 038 FR-012): axes with arrows, a faint grid, an
// optional goal line, and points joined only where two days in a row have a value. Drawn by hand so it carries the
// boards' look; the same numbers are offered as a table next to it (WebChartCard).
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';

class WebLineChart extends StatelessWidget {
  const WebLineChart({
    required this.values,
    required this.yMax,
    required this.yTicks,
    this.yLabels,
    this.goal,
    this.goalLabel,
    this.highlight,
    this.highlightLabel,
    this.peak,
    this.peakLabel,
    this.height = 260,
    super.key,
  });

  /// One value per day (index 0 is day 1); null for a day with no value.
  final List<double?> values;
  final double yMax;
  final List<double> yTicks;

  /// Text for each tick; the tick value itself when null.
  final List<String>? yLabels;
  final double? goal;
  final String? goalLabel;

  /// Index of a point drawn in the lantern colour, with [highlightLabel] beside it.
  final int? highlight;
  final String? highlightLabel;

  /// Index of the highest point, with [peakLabel] above it.
  final int? peak;
  final String? peakLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _ChartPainter(
            values: values,
            yMax: yMax,
            yTicks: yTicks,
            yLabels: yLabels,
            goal: goal,
            goalLabel: goalLabel,
            highlight: highlight,
            highlightLabel: highlightLabel,
            peak: peak,
            peakLabel: peakLabel,
            p: p,
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.values,
    required this.yMax,
    required this.yTicks,
    required this.yLabels,
    required this.goal,
    required this.goalLabel,
    required this.highlight,
    required this.highlightLabel,
    required this.peak,
    required this.peakLabel,
    required this.p,
  });

  final List<double?> values;
  final double yMax;
  final List<double> yTicks;
  final List<String>? yLabels;
  final double? goal;
  final String? goalLabel;
  final int? highlight;
  final String? highlightLabel;
  final int? peak;
  final String? peakLabel;
  final WebPalette p;

  static const double _left = 76;
  static const double _bottom = 28;
  static const double _top = 22;
  static const double _right = 24;

  /// The axes run past the plot by this much, to their arrow heads.
  static const double _reach = 14;
  static const double _head = 6;

  TextPainter _painter(String text, {Color? c, FontWeight weight = FontWeight.w400}) => TextPainter(
    text: TextSpan(
      text: text,
      style: WebType.body(12, weight: weight, color: c ?? p.ink2),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    TextAlign align = TextAlign.left,
    Color? c,
    FontWeight weight = FontWeight.w400,
  }) {
    final tp = _painter(text, c: c, weight: weight);
    final dx = align == TextAlign.right
        ? at.dx - tp.width
        : align == TextAlign.center
        ? at.dx - tp.width / 2
        : at.dx;
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _left - _right;
    final h = size.height - _bottom - _top;
    final grid = Paint()
      ..color = p.rule.withValues(alpha: .6)
      ..strokeWidth = 1;
    final axis = Paint()
      ..color = p.ink2
      ..strokeWidth = 1.4;
    double y(double v) => _top + h - h * (v / yMax);
    double x(int i) => _left + w * (values.length <= 1 ? 0 : i / (values.length - 1));

    for (var t = 0; t < yTicks.length; t++) {
      final v = yTicks[t];
      canvas.drawLine(Offset(_left, y(v)), Offset(_left + w, y(v)), grid);
      _text(
        canvas,
        yLabels == null ? v.round().toString() : yLabels![t],
        Offset(_left - 10, y(v)),
        align: TextAlign.right,
      );
    }
    for (var i = 0; i < values.length; i++) {
      final day = i + 1;
      if (day == 1 || day % 5 == 0) {
        _text(canvas, '$day', Offset(x(i), size.height - _bottom / 2 + 2), align: TextAlign.center);
      }
    }
    final yTip = Offset(_left, _top - _reach);
    final xTip = Offset(_left + w + _reach, _top + h);
    canvas.drawLine(yTip, Offset(_left, _top + h), axis);
    canvas.drawLine(Offset(_left, _top + h), xTip, axis);
    canvas.drawLine(yTip, yTip + const Offset(-_head, _head), axis);
    canvas.drawLine(yTip, yTip + const Offset(_head, _head), axis);
    canvas.drawLine(xTip, xTip + const Offset(-_head, -_head), axis);
    canvas.drawLine(xTip, xTip + const Offset(-_head, _head), axis);

    if (goal != null) {
      final dash = Paint()
        ..color = p.lamp
        ..strokeWidth = 2;
      for (var dx = _left; dx < _left + w; dx += 12) {
        canvas.drawLine(Offset(dx, y(goal!)), Offset(dx + 6, y(goal!)), dash);
      }
      if (goalLabel != null) {
        // The label moves to the start of the line when today's point would sit on it.
        final lit = highlight;
        final now = lit == null ? null : values[lit];
        final crowded = now != null && x(lit!) > _left + w - 150 && (y(now) - y(goal!)).abs() < 28;
        _text(
          canvas,
          goalLabel!,
          Offset(crowded ? _left + 8 : _left + w, y(goal!) - 12),
          align: crowded ? TextAlign.left : TextAlign.right,
        );
      }
    }

    final line = Paint()
      ..color = p.blue
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = p.blue;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) continue;
      final next = i + 1 < values.length ? values[i + 1] : null;
      if (next != null) canvas.drawLine(Offset(x(i), y(v)), Offset(x(i + 1), y(next)), line);
    }
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) continue;
      final lit = i == highlight;
      canvas.drawCircle(Offset(x(i), y(v)), lit ? 6 : 4.5, lit ? (Paint()..color = p.lamp) : dot);
      if (lit && highlightLabel != null) {
        // Beside the point, on its left when the right edge is too near.
        final fits =
            x(i) + 12 + _painter(highlightLabel!, weight: FontWeight.w700).width <= size.width;
        _text(
          canvas,
          highlightLabel!,
          Offset(x(i) + (fits ? 12 : -12), y(v)),
          align: fits ? TextAlign.left : TextAlign.right,
          c: p.ink,
          weight: FontWeight.w700,
        );
      }
      if (i == peak && peakLabel != null) {
        _text(
          canvas,
          peakLabel!,
          Offset(x(i), y(v) - 15),
          align: TextAlign.center,
          c: p.ink,
          weight: FontWeight.w700,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values ||
      old.p != p ||
      old.goal != goal ||
      old.highlight != highlight ||
      old.highlightLabel != highlightLabel ||
      old.peak != peak ||
      old.peakLabel != peakLabel;
}
