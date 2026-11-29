// 5.2 The DisGret mark of the redesign (Splash, Main and Login boards): a ring with a gap around a
// "D". On the launch screen it draws itself in; elsewhere it is still.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class DisGretMark extends StatelessWidget {
  const DisGretMark({
    required this.size,
    required this.ring,
    required this.mark,
    this.draw = 1,
    this.pop = 1,
    super.key,
  });

  final double size;
  final Color ring;
  final Color mark;

  /// How much of the ring is drawn (0–1); it spins into place as it draws.
  final double draw;

  /// How far the "D" has popped in (0–1, from 0.88 scale and transparent).
  final double pop;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'DisGret',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(ring: ring, markColour: mark, draw: draw, mark: pop),
        ),
      ),
    );
  }
}

/// The ring ([draw] 0–1, spinning into place) around a "D"
/// that pops in ([mark] 0–1, from 0.88 scale). Board geometry: 120 × 120, ring radius 36.
class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.ring,
    required this.markColour,
    required this.draw,
    required this.mark,
  });

  final Color ring;
  final Color markColour;
  final double draw;
  final double mark;

  static const double _board = 120;
  static const double _radius = 36;
  static const double _stroke = 10;

  /// The ring leaves a gap: 190 of its 226 units are drawn.
  static const double _arcShare = 190 / 226;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / _board;
    canvas
      ..save()
      ..scale(s);
    const centre = Offset(_board / 2, _board / 2);
    final spin = -200 * (1 - draw) * math.pi / 180;
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: _radius),
      -60 * math.pi / 180 + spin,
      2 * math.pi * _arcShare * draw,
      false,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round,
    );
    if (mark > 0) {
      final d = Path()
        ..moveTo(47, 44)
        ..lineTo(59, 44)
        ..cubicTo(71, 44, 77, 51, 77, 60)
        ..cubicTo(77, 69, 71, 76, 59, 76)
        ..lineTo(47, 76)
        ..close();
      final pop = AppEasing.enterScale - 0.07 + 0.12 * mark;
      canvas
        ..translate(centre.dx, centre.dy)
        ..scale(pop.clamp(0.88, 1.0))
        ..translate(-centre.dx, -centre.dy)
        ..drawPath(d, Paint()..color = markColour.withValues(alpha: mark));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.draw != draw ||
      oldDelegate.mark != mark ||
      oldDelegate.ring != ring ||
      oldDelegate.markColour != markColour;
}
