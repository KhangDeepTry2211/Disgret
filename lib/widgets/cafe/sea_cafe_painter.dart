// 5.6 Quán San Hô: the cosy room (spec 006 FR-003), in the Environments board's café language
// (spec 030): a warm wall gradient, a rounded wood wainscot and floor, sun beams by day and lamp
// light by night, flat bunting, pendant lamps with wide shades and a round rug under Gret's desk.
// Windows, the counter, tables, plants and characters are widgets on top (sea_cafe_scene).
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class SeaCafePainter extends CustomPainter {
  const SeaCafePainter({required this.isNight});

  final bool isNight;

  static Paint _fill(Color colour) => Paint()..color = colour;

  static Paint _line(Color colour, double width) => Paint()
    ..color = colour
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final floorTop = size.height * AppCafe.floorTop;
    final panelTop = floorTop - size.height * AppCafe.panelHeight;

    final wall = Rect.fromLTRB(0, 0, size.width, floorTop);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isNight ? AppCafe.wallNight : AppCafe.wallDay,
        ).createShader(wall),
    );

    // Wainscot under a rounded rail.
    canvas
      ..drawRect(
        Rect.fromLTRB(0, panelTop, size.width, floorTop),
        _fill(isNight ? AppCafe.panelNight : AppCafe.panelDay),
      )
      ..drawLine(
        Offset(0, panelTop),
        Offset(size.width, panelTop),
        _line(isNight ? AppCafe.plankNight : AppCafe.counterDay, 6),
      );

    canvas.drawRect(
      Rect.fromLTRB(0, floorTop, size.width, size.height),
      _fill(isNight ? AppCafe.floorNight : AppCafe.floorDay),
    );
    // Three wide boards, opening towards the viewer.
    for (var i = 1; i < 4; i++) {
      final y = floorTop + (size.height - floorTop) * i * i / 12;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        _line(isNight ? AppCafe.plankNight : AppCafe.plankDay, 3),
      );
    }

    if (isNight) {
      for (final x in AppCafe.lampXs) {
        _glow(canvas, Offset(size.width * x, floorTop + size.height * 0.06), size.width * 0.3);
      }
    } else {
      for (final window in const [AppCafe.leftWindow, AppCafe.rightWindow]) {
        _beam(canvas, size, window, floorTop);
      }
    }

    // A round rug under Gret's desk at the front.
    final rug = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * AppCafe.rugY),
      width: size.width * AppCafe.rugWidth,
      height: size.height * AppCafe.rugHeight,
    );
    canvas
      ..drawOval(rug, _fill(isNight ? AppCafe.rugNight : AppCafe.rug))
      ..drawOval(
        rug.deflate(size.width * 0.04),
        _fill(AppCafe.rugBorder.withValues(alpha: isNight ? 0.35 : 0.6)),
      );

    _bunting(canvas, size);
    for (final x in AppCafe.lampXs) {
      _lamp(canvas, Offset(size.width * x, size.height * 0.12));
    }
  }

  /// Daylight falling from a window across the floor.
  void _beam(Canvas canvas, Size size, Rect window, double floorTop) {
    final left = window.left * size.width;
    final right = window.right * size.width;
    final towardsCentre = (0.5 - window.center.dx) * size.width * 0.6;
    final path = Path()
      ..moveTo(left, floorTop)
      ..lineTo(right, floorTop)
      ..lineTo(right + towardsCentre + size.width * 0.08, size.height)
      ..lineTo(left + towardsCentre - size.width * 0.04, size.height)
      ..close();
    canvas.drawPath(path, _fill(AppCafe.sunBeam));
  }

  void _glow(Canvas canvas, Offset centre, double radius) {
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [AppCafe.lamp.withValues(alpha: 0.28), AppCafe.lamp.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );
  }

  void _bunting(Canvas canvas, Size size) {
    const flags = 9;
    final step = size.width / flags;
    // Never so short that a small preview squashes the flags into dashes.
    final height = (size.height * 0.045).clamp(18.0, double.infinity);
    final string = Path()..moveTo(0, 2);
    for (var i = 0; i < flags; i++) {
      string.quadraticBezierTo(i * step + step / 2, 7, (i + 1) * step, 2);
    }
    canvas.drawPath(string, _line(AppCafe.cord, 2));
    for (var i = 0; i < flags; i++) {
      final left = i * step;
      final path = Path()
        ..moveTo(left + 5, 5)
        ..lineTo(left + step - 5, 5)
        ..lineTo(left + step / 2, height)
        ..close();
      final colour = AppCafe.bunting[i % AppCafe.bunting.length];
      canvas
        ..drawPath(path, _fill(colour))
        ..drawPath(path, _line(colour, 3)..strokeJoin = StrokeJoin.round);
      if (isNight) canvas.drawCircle(Offset(left + step, 3), 2.6, _fill(AppCafe.lamp));
    }
  }

  /// A pendant lamp: a cord, a glowing bulb and a wide shade (the board's lamp).
  void _lamp(Canvas canvas, Offset bottom) {
    canvas.drawLine(Offset(bottom.dx, 0), bottom, _line(AppCafe.cord, 3));
    _glow(canvas, bottom.translate(0, 14), isNight ? 46 : 28);
    canvas
      ..drawCircle(bottom.translate(0, 12), 8, _fill(AppCafe.bulb))
      ..drawPath(
        Path()
          ..moveTo(bottom.dx - 18, bottom.dy + 12)
          ..lineTo(bottom.dx - 10, bottom.dy)
          ..lineTo(bottom.dx + 10, bottom.dy)
          ..lineTo(bottom.dx + 18, bottom.dy + 12)
          ..close(),
        _fill(AppCafe.lampShade),
      );
  }

  @override
  bool shouldRepaint(SeaCafePainter oldDelegate) => oldDelegate.isNight != isNight;
}
