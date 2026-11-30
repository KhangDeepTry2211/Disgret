// 5.3 Gret và biển sống: the eight seas in the Environments board's language (spec 030): a sky
// gradient with the sun or the moon, three soft waves, a rounded sea floor and a few large flat
// shapes that tell each sea apart. Each sea has its own day and night colours (AppSea). Water
// blends to murky below 70 clarity, litter drifts below 40, fish swim from 70 (specs 003, 013,
// 014). Everything moves on the scene's one slow loop and stands still with animations removed.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/mascot_species.dart';
import '../../theme/app_theme.dart';

class SeaPainter extends CustomPainter {
  SeaPainter({
    required this.loop,
    required this.clarity,
    required this.isNight,
    this.place = SeaPlace.home,
    this.skyShare = defaultSkyShare,
  }) : super(repaint: loop);

  /// Which sea (Góc của Gret, spec 004): colours and shapes change, the meaning does not.
  final SeaPlace place;

  /// 0–1, repeating; drives waves, bubbles and fish. Stays at 0 without animations.
  final Animation<double> loop;

  /// 0–100.
  final double clarity;
  final bool isNight;

  static const double defaultSkyShare = 0.30;

  /// Share of the height above the water (Hôm nay's full-screen sea uses less, spec 010).
  final double skyShare;

  /// 0 when the sea is clear (≥ 70), 1 when it is fully murky (0).
  static double _murkOf(double clarity) => ((70 - clarity) / 70).clamp(0.0, 1.0);

  /// Colour of water band [band] (0 top, 2 deepest) for this clarity, time of day and sea.
  static Color bandColour(
    int band, {
    required double clarity,
    required bool isNight,
    SeaPlace place = SeaPlace.home,
  }) {
    final clear = AppSea.lookOf(place, isNight: isNight).water;
    final murky = isNight ? AppSea.murkyNight : AppSea.murkyDay;
    return Color.lerp(clear[band], murky[band], _murkOf(clarity))!;
  }

  /// The deepest water: Hôm nay fills the screen with it under the scrolled sea (spec 010).
  static Color deepColour({
    required double clarity,
    required bool isNight,
    SeaPlace place = SeaPlace.home,
  }) => bandColour(2, clarity: clarity, isNight: isNight, place: place);

  static Paint _fill(Color colour) => Paint()..color = colour;

  static Paint _line(Color colour, double width) => Paint()
    ..color = colour
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = loop.value;
    final w = size.width;
    final h = size.height;
    final surface = h * skyShare;
    // Shapes are sized by the shorter side, so a tall scene does not stretch them.
    final unit = math.min(w, h) / 100;
    final look = AppSea.lookOf(place, isNight: isNight);

    final sky = Offset.zero & size;
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: look.sky,
        ).createShader(Rect.fromLTWH(0, 0, w, math.max(surface, 1))),
    );
    _skyLights(canvas, w, surface, unit);
    // Shapes that stand on the horizon, behind the water.
    if (place == SeaPlace.ice) {
      _iceberg(canvas, Offset(w * 0.18, surface), unit * 17, t, 0);
      _iceberg(canvas, Offset(w * 0.84, surface), unit * 12, t, 0.4);
    }
    if (place == SeaPlace.sunset) _palm(canvas, Offset(w * 0.88, surface + unit * 2), unit);

    const tops = [0.0, 0.50, 0.72];
    for (var i = 0; i < 3; i++) {
      _wave(
        canvas,
        size,
        top: i == 0 ? surface : h * tops[i],
        amplitude: unit * 2.6,
        phase: i * 2.1,
        drift: math.sin(2 * math.pi * t + i * 2) * unit * (i.isEven ? 4 : -4),
        colour: bandColour(i, clarity: clarity, isNight: isNight, place: place),
        crest: i == 0,
      );
    }

    _scenery(canvas, size, unit, t);
    _floor(canvas, size, look.floor);
    _frontScenery(canvas, size, unit, t);

    if (isNight) _glows(canvas, size, unit, t);
    _bubbles(canvas, size, unit, t);
    if (clarity >= 70 && place != SeaPlace.deep) {
      for (final (dx, dy, scale) in const [(0.0, 0.0, 1.0), (-0.09, 0.04, 0.75)]) {
        _fish(canvas, size, unit * scale, progress: (t + dx) % 1, row: 0.62 + dy);
      }
      _fish(canvas, size, unit * 0.7, progress: (t + 0.5) % 1, row: 0.82);
    }
    if (clarity < 40) {
      _bottle(canvas, Offset(w * 0.22, h * 0.56 + math.sin(t * 2 * math.pi) * 3), unit);
      _bag(canvas, Offset(w * 0.80, h * 0.66 + math.cos(t * 2 * math.pi) * 3), unit);
    }
  }

  /// The sun by day, a crescent and four stars by night; a big low sun over the sunset bay.
  void _skyLights(Canvas canvas, double w, double surface, double unit) {
    final radius = math.min(unit * 7, surface * 0.28);
    // The sunset bay's palm stands on the right: its moon rises left of it.
    final at = Offset(w * (place == SeaPlace.sunset ? 0.66 : 0.78), surface * 0.48);
    if (isNight) {
      canvas
        ..drawCircle(at, radius, _fill(AppSea.moon))
        ..drawCircle(
          at.translate(radius * 0.42, -radius * 0.3),
          radius * 0.9,
          _fill(AppSea.lookOf(place, isNight: true).sky.first),
        );
      for (final (x, y) in const [(0.12, 0.3), (0.34, 0.16), (0.5, 0.46), (0.92, 0.2)]) {
        canvas.drawCircle(Offset(w * x, surface * y), unit * 0.7, _fill(AppSea.star));
      }
    } else if (place == SeaPlace.sunset) {
      canvas.drawCircle(Offset(w * 0.42, surface), radius * 2.4, _fill(AppSea.sunsetSun));
    } else if (place != SeaPlace.deep) {
      canvas.drawCircle(at, radius, _fill(AppSea.sun));
    }
  }

  /// A soft wave across the whole width, a little wider than the scene so it can drift.
  void _wave(
    Canvas canvas,
    Size size, {
    required double top,
    required double amplitude,
    required double phase,
    required double drift,
    required Color colour,
    required bool crest,
  }) {
    const steps = 24;
    final spare = size.width * 0.1;
    final span = size.width + spare * 2;
    final line = Path();
    for (var s = 0; s <= steps; s++) {
      final x = -spare + span * s / steps;
      final y = top + amplitude * math.sin(phase + s / steps * 2 * math.pi * 1.4);
      s == 0 ? line.moveTo(x, y) : line.lineTo(x, y);
    }
    final water = Path.from(line)
      ..lineTo(size.width + spare, size.height)
      ..lineTo(-spare, size.height)
      ..close();
    canvas
      ..save()
      ..translate(drift, 0)
      ..drawPath(water, _fill(colour));
    if (crest) canvas.drawPath(line, _line(AppSea.crest, 2.5));
    canvas.restore();
  }

  /// The rounded floor: a back mound and a front one.
  void _floor(Canvas canvas, Size size, Color colour) {
    final w = size.width;
    final h = size.height;
    final top = h * AppSea.floorTop;
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, top - h * 0.015)
          ..quadraticBezierTo(w * 0.3, top - h * 0.05, w * 0.62, top)
          ..quadraticBezierTo(w * 0.84, top + h * 0.025, w, top - h * 0.03)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        _fill(Color.lerp(colour, AppSea.floorShade, 0.18)!),
      )
      ..drawPath(
        Path()
          ..moveTo(0, top + h * 0.025)
          ..quadraticBezierTo(w * 0.35, top + h * 0.005, w * 0.55, top + h * 0.035)
          ..quadraticBezierTo(w * 0.8, top + h * 0.06, w, top + h * 0.02)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        _fill(colour),
      );
  }

  /// Large shapes standing behind the floor.
  void _scenery(Canvas canvas, Size size, double unit, double t) {
    final w = size.width;
    final base = size.height * AppSea.floorTop;
    switch (place) {
      case SeaPlace.home:
        for (final (x, height, offset, colour) in [
          (0.09, 24.0, 0.0, AppSea.seaweed),
          (0.16, 17.0, 1.3, AppSea.seaweedBack),
          (0.89, 21.0, 2.1, AppSea.seaweed),
        ]) {
          _frond(
            canvas,
            Offset(w * x, base + unit * 3),
            unit * height,
            t,
            offset,
            unit * 4,
            colour,
          );
        }
      case SeaPlace.coral:
        _coral(canvas, Offset(w * 0.12, base + unit * 3), unit * 24, AppSea.coralPink);
        _coral(canvas, Offset(w * 0.85, base + unit * 3), unit * 30, AppSea.coralOrange);
        _coral(canvas, Offset(w * 0.68, base + unit * 4), unit * 15, AppSea.coralPurple);
      case SeaPlace.ice:
        _iceShard(canvas, Offset(w * 0.1, base + unit * 3), unit * 17);
        _iceShard(canvas, Offset(w * 0.9, base + unit * 3), unit * 23);
      case SeaPlace.deep:
        for (final (x, y, scale) in const [(0.82, 0.54, 1.0), (0.16, 0.68, 0.65)]) {
          _jellyfish(
            canvas,
            Offset(w * x, size.height * y + math.sin(t * 2 * math.pi + x * 9) * unit * 3),
            unit * 8 * scale,
          );
        }
      case SeaPlace.kelp:
        for (final (x, height, offset, colour) in [
          (0.07, 62.0, 0.0, AppSea.kelpGold),
          (0.19, 46.0, 1.4, AppSea.kelpOlive),
          (0.84, 66.0, 2.2, AppSea.kelpOlive),
          (0.95, 42.0, 3.1, AppSea.kelpGold),
        ]) {
          _frond(
            canvas,
            Offset(w * x, base + unit * 4),
            unit * height,
            t,
            offset,
            unit * 5,
            colour,
          );
        }
      case SeaPlace.volcano:
        _volcano(canvas, Offset(w * 0.18, base + unit * 3), unit * 26, t);
        _volcano(canvas, Offset(w * 0.84, base + unit * 3), unit * 19, t + 0.4);
      case SeaPlace.sunken:
        _ruins(canvas, w, base + unit * 3, unit);
      case SeaPlace.sunset:
        _coral(canvas, Offset(w * 0.1, base + unit * 3), unit * 15, AppSea.sunsetCoral);
    }
  }

  /// Small things lying on the floor.
  void _frontScenery(Canvas canvas, Size size, double unit, double t) {
    final w = size.width;
    final h = size.height;
    final y = h * 0.955;
    switch (place) {
      case SeaPlace.home || SeaPlace.coral:
        _star(canvas, Offset(w * 0.78, y), unit * 3.2, AppSea.coralOrange);
      case SeaPlace.sunset:
        _star(canvas, Offset(w * 0.22, y), unit * 3.6, AppSea.coralPink);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.7, y), width: unit * 7, height: unit * 4),
          _fill(AppSea.shell),
        );
      case SeaPlace.sunken:
        final glint = 0.4 + 0.6 * math.sin(t * 2 * math.pi * 2).abs();
        _star(canvas, Offset(w * 0.4, y), unit * 2.6, AppSea.glint.withValues(alpha: glint));
      case SeaPlace.ice || SeaPlace.deep || SeaPlace.kelp || SeaPlace.volcano:
        break;
    }
  }

  /// A swaying leaf of weed: one thick rounded stroke with a lighter middle line.
  void _frond(
    Canvas canvas,
    Offset base,
    double height,
    double t,
    double offset,
    double width,
    Color colour,
  ) {
    final sway = math.sin(t * 2 * math.pi + offset) * width * 0.6;
    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..cubicTo(
        base.dx - width * 1.6,
        base.dy - height * 0.35,
        base.dx + width * 1.6 + sway,
        base.dy - height * 0.65,
        base.dx + sway,
        base.dy - height,
      );
    final shade = isNight ? Color.lerp(colour, AppSea.skyNight, AppSea.nightBlend)! : colour;
    canvas
      ..drawPath(path, _line(shade, width))
      ..drawPath(path, _line(AppSea.highlight, width * 0.25));
  }

  Color _dim(Color colour) =>
      isNight ? Color.lerp(colour, AppSea.skyNight, AppSea.nightBlend)! : colour;

  /// A branching coral drawn with thick rounded strokes.
  void _coral(Canvas canvas, Offset base, double height, Color colour) {
    final paint = _line(
      isNight ? Color.lerp(colour, AppSea.plankton, 0.25)! : colour,
      height * 0.17,
    );
    for (final (x1, y1, x2, y2) in const [
      (0.0, 0.0, 0.0, 0.88),
      (0.0, 0.3, -0.34, 0.66),
      (0.0, 0.46, 0.32, 0.76),
    ]) {
      canvas.drawLine(
        base.translate(x1 * height, -y1 * height),
        base.translate(x2 * height, -y2 * height),
        paint,
      );
    }
  }

  /// A starfish with rounded points.
  void _star(Canvas canvas, Offset centre, double radius, Color colour) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.5;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = centre + Offset(math.cos(angle) * r, math.sin(angle) * r);
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas
      ..drawPath(path, _fill(_dim(colour)))
      ..drawPath(path, _line(_dim(colour), radius * 0.35));
  }

  void _iceberg(Canvas canvas, Offset waterline, double height, double t, double offset) {
    final y = waterline.dy + math.sin(t * 2 * math.pi + offset * 6) * height * 0.05;
    final x = waterline.dx;
    final berg = Path()
      ..moveTo(x - height, y + height * 0.35)
      ..lineTo(x - height * 0.4, y - height * 0.55)
      ..lineTo(x - height * 0.05, y - height * 0.3)
      ..lineTo(x + height * 0.4, y - height * 0.85)
      ..lineTo(x + height, y + height * 0.35)
      ..close();
    canvas
      ..drawPath(berg, _fill(_dim(AppSea.iceberg)))
      ..drawPath(berg, _line(_dim(AppSea.iceberg), height * 0.12));
  }

  void _iceShard(Canvas canvas, Offset base, double height) {
    for (final (dx, scale, colour) in [
      (-0.35, 0.65, AppSea.icebergShade),
      (0.1, 1.0, AppSea.iceberg),
    ]) {
      final at = base.translate(dx * height, 0);
      final shard = Path()
        ..moveTo(at.dx - height * 0.28 * scale, at.dy)
        ..lineTo(at.dx, at.dy - height * scale)
        ..lineTo(at.dx + height * 0.28 * scale, at.dy)
        ..close();
      canvas
        ..drawPath(shard, _fill(_dim(colour)))
        ..drawPath(shard, _line(_dim(colour), height * 0.1));
    }
  }

  void _jellyfish(Canvas canvas, Offset centre, double radius) {
    if (isNight) canvas.drawCircle(centre, radius * 1.8, _fill(AppSea.jellyGlow));
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      math.pi,
      math.pi,
      true,
      _fill(AppSea.jelly),
    );
    final tentacle = _line(AppSea.jelly, radius * 0.18);
    for (var i = 0; i < 3; i++) {
      final x = centre.dx - radius * 0.55 + i * radius * 0.55;
      canvas.drawPath(
        Path()
          ..moveTo(x, centre.dy)
          ..quadraticBezierTo(
            x - radius * 0.4,
            centre.dy + radius * 0.7,
            x,
            centre.dy + radius * 1.4,
          ),
        tentacle,
      );
    }
  }

  /// A rounded cone with a glowing mouth and a few bubbles from it.
  void _volcano(Canvas canvas, Offset base, double height, double t) {
    final cone = Path()
      ..moveTo(base.dx - height * 0.95, base.dy)
      ..quadraticBezierTo(
        base.dx - height * 0.35,
        base.dy - height * 0.4,
        base.dx - height * 0.22,
        base.dy - height,
      )
      ..lineTo(base.dx + height * 0.22, base.dy - height)
      ..quadraticBezierTo(
        base.dx + height * 0.35,
        base.dy - height * 0.4,
        base.dx + height * 0.95,
        base.dy,
      )
      ..close();
    final mouth = base.translate(0, -height);
    final glow = isNight ? 1.0 : 0.6 + 0.4 * math.sin(t * 2 * math.pi * 2).abs();
    canvas
      ..drawCircle(mouth, height * 0.34, _fill(AppSea.lava.withValues(alpha: 0.25 * glow)))
      ..drawPath(cone, _fill(_dim(AppSea.volcanoRock)))
      ..drawLine(
        mouth.translate(-height * 0.2, 0),
        mouth.translate(height * 0.2, 0),
        _line(AppSea.lava.withValues(alpha: glow), height * 0.14),
      )
      ..drawLine(
        mouth.translate(height * 0.04, height * 0.05),
        mouth.translate(height * 0.12, height * 0.42),
        _line(AppSea.lava.withValues(alpha: glow * 0.8), height * 0.07),
      );
  }

  /// Round columns, an arch and a far temple whose windows light up at night.
  void _ruins(Canvas canvas, double w, double base, double unit) {
    final far = _fill(_dim(AppSea.stoneShade).withValues(alpha: 0.55));
    canvas
      ..drawRRect(
        RRect.fromLTRBR(w * 0.64, base - unit * 36, w * 0.86, base, Radius.circular(unit * 3)),
        far,
      )
      ..drawPath(
        Path()
          ..moveTo(w * 0.62, base - unit * 34)
          ..lineTo(w * 0.75, base - unit * 47)
          ..lineTo(w * 0.88, base - unit * 34)
          ..close(),
        far,
      );
    if (isNight) {
      for (final x in const [0.69, 0.78]) {
        canvas.drawRRect(
          RRect.fromLTRBR(
            w * x,
            base - unit * 26,
            w * x + unit * 4,
            base - unit * 19,
            Radius.circular(unit * 2),
          ),
          _fill(AppSea.glint),
        );
      }
    }
    final stone = _fill(_dim(AppSea.stone));
    for (final (x, height) in const [(0.07, 30.0), (0.22, 21.0)]) {
      final column = Rect.fromLTRB(w * x, base - unit * height, w * x + unit * 6, base);
      canvas
        ..drawRRect(RRect.fromRectAndRadius(column, Radius.circular(unit * 2)), stone)
        ..drawRRect(
          RRect.fromLTRBR(
            column.left - unit * 2,
            column.top - unit * 3,
            column.right + unit * 2,
            column.top + unit,
            Radius.circular(unit * 2),
          ),
          stone,
        )
        ..drawCircle(
          Offset(column.center.dx, column.top - unit * 2),
          unit * 2.2,
          _fill(AppSea.moss),
        );
    }
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.09, base - unit * 31)
        ..quadraticBezierTo(w * 0.16, base - unit * 46, w * 0.24, base - unit * 23),
      _line(_dim(AppSea.stone), unit * 4),
    );
  }

  /// A palm leaning over the horizon.
  void _palm(Canvas canvas, Offset root, double unit) {
    final crown = root.translate(-unit * 7, -unit * 17);
    final paint = _line(AppSea.palmShadow, unit * 2.4);
    canvas.drawPath(
      Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(root.dx - unit, root.dy - unit * 11, crown.dx, crown.dy),
      paint,
    );
    for (final (dx, dy) in const [
      (-11.0, 2.0),
      (-8.0, -6.0),
      (1.0, -9.0),
      (9.0, -4.0),
      (10.0, 4.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(crown.dx, crown.dy)
          ..quadraticBezierTo(
            crown.dx + dx * unit * 0.6,
            crown.dy + dy * unit * 0.9 - unit * 2,
            crown.dx + dx * unit,
            crown.dy + dy * unit,
          ),
        paint,
      );
    }
  }

  /// The glowing dots of the night sea (Environments board), twinkling in place.
  void _glows(Canvas canvas, Size size, double unit, double t) {
    for (var i = 0; i < 7; i++) {
      final glow = 0.25 + 0.75 * math.sin((t + i / 7) * math.pi * 2).abs();
      final y = skyShare + 0.12 + ((i * 29) % 70) / 100 * (AppSea.floorTop - skyShare - 0.15);
      canvas.drawCircle(
        Offset(size.width * (0.08 + ((i * 47) % 86) / 100), size.height * y),
        unit * (0.8 + (i % 2) * 0.5),
        _fill(AppSea.plankton.withValues(alpha: glow * 0.8)),
      );
    }
  }

  /// Bubbles rise from the bottom; fewer when the sea is murky.
  void _bubbles(Canvas canvas, Size size, double unit, double t) {
    final count = clarity >= 70 ? 5 : (clarity >= 40 ? 3 : 2);
    for (var i = 0; i < count; i++) {
      final progress = (t + i / count) % 1;
      final x = size.width * (0.2 + 0.6 * ((i * 37) % 100) / 100) + math.sin(progress * 6 + i) * 4;
      final y = size.height - progress * size.height * (1 - skyShare);
      canvas.drawCircle(Offset(x, y), unit * (1.2 + (i % 3) * 0.5), _line(AppSea.bubble, 1.5));
    }
  }

  void _fish(
    Canvas canvas,
    Size size,
    double unit, {
    required double progress,
    required double row,
  }) {
    final x = -unit * 12 + (size.width + unit * 24) * progress;
    final y = size.height * row;
    final body = Rect.fromCenter(center: Offset(x, y), width: unit * 9, height: unit * 6);
    final tail = Path()
      ..moveTo(body.left + unit, y)
      ..lineTo(body.left - unit * 3.5, y - unit * 2.6)
      ..lineTo(body.left - unit * 3.5, y + unit * 2.6)
      ..close();
    canvas
      ..drawPath(tail, _fill(_dim(AppSea.fishFin)))
      ..drawOval(body, _fill(_dim(AppSea.fish)))
      ..drawCircle(
        Offset(body.right - unit * 2.4, y - unit * 0.6),
        unit * 0.8,
        _fill(AppSea.fishEye),
      );
  }

  void _bottle(Canvas canvas, Offset centre, double unit) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(-0.5);
    final body = Rect.fromCenter(center: Offset.zero, width: unit * 5, height: unit * 12);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(body, Radius.circular(unit * 2)), _fill(AppSea.litter))
      ..drawRRect(
        RRect.fromLTRBR(-unit * 1.3, -unit * 8.5, unit * 1.3, -unit * 5, Radius.circular(unit)),
        _fill(AppSea.litter),
      )
      ..drawRect(
        Rect.fromCenter(center: Offset.zero, width: unit * 5, height: unit * 3.4),
        _fill(AppSea.litterLabel),
      )
      ..restore();
  }

  void _bag(Canvas canvas, Offset centre, double unit) {
    final r = unit * 5;
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx - r, centre.dy - r * 0.8)
        ..quadraticBezierTo(centre.dx, centre.dy - r * 1.5, centre.dx + r, centre.dy - r * 0.8)
        ..lineTo(centre.dx + r * 1.2, centre.dy + r)
        ..quadraticBezierTo(centre.dx, centre.dy + r * 1.5, centre.dx - r * 1.2, centre.dy + r)
        ..close(),
      _fill(AppSea.litter.withValues(alpha: 0.8)),
    );
  }

  @override
  bool shouldRepaint(SeaPainter oldDelegate) =>
      oldDelegate.clarity != clarity ||
      oldDelegate.isNight != isNight ||
      oldDelegate.loop != loop ||
      oldDelegate.place != place ||
      oldDelegate.skyShare != skyShare;
}
