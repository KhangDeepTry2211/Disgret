// 5.4 The sea of Trang chủ (spec 038, WebToday): sky, sun or moon, clouds, waves and a few fish,
// painted in code so the web app ships no picture for it. Dizzy and the cards sit on top.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class WebSeaHero extends StatelessWidget {
  const WebSeaHero({required this.night, required this.child, this.height = 330, super.key});

  /// The dark theme shows the sea at night.
  final bool night;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: CustomPaint(painter: _SeaPainter(night: night)),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _SeaPainter extends CustomPainter {
  const _SeaPainter({required this.night});

  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final sky = night
        ? const [Color(0xFF0B1840), Color(0xFF1B2F78)]
        : const [Color(0xFF7DB5FF), Color(0xFFB8DAFF)];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
        ).createShader(rect),
    );

    // Sun or moon, with a soft halo.
    final sun = Offset(w * .36, h * .40);
    // Never bigger than on the 330 px hero: the narrow layout is much taller.
    final unit = math.min(h, 330.0);
    canvas.drawCircle(
      sun,
      unit * .20,
      Paint()
        ..color = (night ? const Color(0xFFDCE6FF) : const Color(0xFFFFE9A0)).withValues(
          alpha: .35,
        ),
    );
    canvas.drawCircle(
      sun,
      unit * .13,
      Paint()..color = night ? const Color(0xFFEAF0FF) : const Color(0xFFFFE070),
    );

    // Clouds (day) or stars (night).
    if (night) {
      final star = Paint()..color = const Color(0xFFEAF0FF).withValues(alpha: .8);
      final rnd = math.Random(7);
      for (var i = 0; i < 26; i++) {
        canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .5), 1.3, star);
      }
    } else {
      final cloud = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .85);
      for (final c in [Offset(w * .24, h * .30), Offset(w * .70, h * .36)]) {
        canvas.drawOval(Rect.fromCenter(center: c, width: 120, height: 26), cloud);
        canvas.drawOval(
          Rect.fromCenter(center: c + const Offset(26, -12), width: 70, height: 26),
          cloud,
        );
      }
    }

    // Water: three bands, the deepest at the bottom.
    final waterTop = h * .60;
    final water = Path()
      ..moveTo(0, waterTop)
      ..quadraticBezierTo(w * .25, waterTop - 22, w * .5, waterTop)
      ..quadraticBezierTo(w * .75, waterTop + 22, w, waterTop - 6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      water,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF16328F), Color(0xFF0A1A55)]
              : const [Color(0xFF2E78E8), Color(0xFF1349B8)],
        ).createShader(Rect.fromLTWH(0, waterTop, w, h - waterTop)),
    );

    // Fish and bubbles.
    final fish = Paint()..color = night ? const Color(0xFF5B8CE8) : const Color(0xFF52B5F0);
    for (final f in [
      Offset(w * .16, h * .88),
      Offset(w * .33, h * .93),
      Offset(w * .70, h * .93),
      Offset(w * .86, h * .90),
    ]) {
      canvas.drawOval(Rect.fromCenter(center: f, width: 34, height: 15), fish);
      final tail = Path()
        ..moveTo(f.dx + 14, f.dy)
        ..lineTo(f.dx + 25, f.dy - 8)
        ..lineTo(f.dx + 25, f.dy + 8)
        ..close();
      canvas.drawPath(tail, fish);
    }
    final bubble = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: .5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final b in [
      Offset(w * .12, h * .78),
      Offset(w * .22, h * .69),
      Offset(w * .67, h * .73),
    ]) {
      canvas.drawCircle(b, 5, bubble);
    }
  }

  @override
  bool shouldRepaint(_SeaPainter old) => old.night != night;
}
