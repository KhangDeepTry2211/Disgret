// 5.1 The sea band (specs 027 and 028, Main and Login boards): a night sky with stars and a moon,
// or by day a blue sky with the sun; a dashed arc and two drifting waves, with an optional Gret
// and controls on top. The page's rounded sheet overlaps its bottom from AppNight.sheetTop. Waves
// stand still with animations removed.
// Hôm nay (lead's request, 2026-12-05): the band can fill a taller space, with Gret and the waves
// dropped lower, and life under the water (rising bubbles, fish, light), still with animations off.
// Later that day: an optional [SeaBand.floor] in front of that life (Gret's home on Hôm nay).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class SeaBand extends StatefulWidget {
  const SeaBand({
    this.day = false,
    this.gret,
    this.overlay,
    this.fill = false,
    this.drop = 0,
    this.gretLeft = AppNight.gretLeft,
    this.life = false,
    this.floor,
    super.key,
  });

  /// The day sea; false draws the night sea of the current mode.
  final bool day;

  /// Placed where the boards put Gret (scaled with the width).
  final Widget? gret;

  /// Controls over the sky (logo, bell, back button…), filling the band.
  final Widget? overlay;

  /// Fill the height the parent gives instead of the board's (Hôm nay's sea grows).
  final bool fill;

  /// How much lower than on the board Gret, the waves, the sun and the moon sit (board units).
  final double drop;

  /// Gret's left edge on the board.
  final double gretLeft;

  /// Bubbles, fish and light under the water.
  final bool life;

  /// The sea floor, in front of the life and filling the band: built with the water's top (in
  /// logical pixels from the band's top) and the life's loop, for things that sway.
  final Widget Function(double waterTop, Animation<double> loop)? floor;

  @override
  State<SeaBand> createState() => _SeaBandState();
}

class _SeaBandState extends State<SeaBand> with TickerProviderStateMixin {
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: AppNight.driftBack,
  );
  late final AnimationController _front = AnimationController(
    vsync: this,
    duration: AppNight.driftFront,
  );
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: AppNight.lifeLoop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate();
  }

  @override
  void didUpdateWidget(SeaBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.life != widget.life) _animate();
  }

  void _animate() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    for (final wave in [_back, _front]) {
      if (still) {
        wave
          ..stop()
          ..value = 0;
      } else if (!wave.isAnimating) {
        wave.repeat(reverse: true);
      }
    }
    if (still || !widget.life) {
      _life
        ..stop()
        ..value = 0;
    } else if (!_life.isAnimating) {
      _life.repeat();
    }
  }

  @override
  void dispose() {
    _back.dispose();
    _front.dispose();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.day ? AppNight.day : AppNight.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = width / AppNight.width;
        final height = widget.fill && constraints.hasBoundedHeight
            ? constraints.maxHeight
            : AppNight.height * scale;
        final drop = widget.drop;
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _BandPainter(
                        night: night,
                        scale: scale,
                        back: _back,
                        front: _front,
                        drop: drop,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.gret != null)
                Positioned(
                  left: widget.gretLeft * scale,
                  top: (AppNight.gretTop + drop) * scale,
                  width: AppNight.gretWidth * scale,
                  child: widget.gret!,
                ),
              // The front wave covers Gret's lower half, so Gret sits in the water (board).
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _BandPainter(
                      night: night,
                      scale: scale,
                      back: _back,
                      front: _front,
                      drop: drop,
                      layer: _Layer.front,
                    ),
                  ),
                ),
              ),
              if (widget.life)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _LifePainter(
                            scale: scale,
                            water: _BandPainter.frontTop + drop,
                            loop: _life,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.floor case final floor?)
                Positioned.fill(child: floor((_BandPainter.frontTop + drop) * scale, _life)),
              if (widget.overlay != null) Positioned.fill(child: widget.overlay!),
            ],
          ),
        );
      },
    );
  }
}

/// The sky with the back wave, or the front wave with its crest.
enum _Layer { sky, front }

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.night,
    required this.scale,
    required this.back,
    required this.front,
    this.drop = 0,
    this.layer = _Layer.sky,
  }) : super(repaint: layer == _Layer.sky ? back : front);

  /// The back and front waves' tops on the board.
  static const double backTop = 138;
  static const double frontTop = 154;

  final _Layer layer;
  final double drop;

  final AppNight night;
  final double scale;
  final Animation<double> back;
  final Animation<double> front;

  // Stars on the board: x, y, radius, opacity.
  static const _stars = [
    (150.0, 34.0, 1.6, 0.8),
    (206.0, 60.0, 1.4, 0.6),
    (250.0, 26.0, 1.8, 0.85),
    (300.0, 70.0, 1.4, 0.6),
    (120.0, 92.0, 1.4, 0.5),
    (352.0, 40.0, 1.6, 0.7),
    (184.0, 108.0, 1.2, 0.5),
  ];

  Path _wave(double top, {required bool closed, double bottom = AppNight.height}) {
    // One wave of the board: a soft S-curve repeated across, from x −30 to 420.
    final path = Path()
      ..moveTo(-30, top)
      ..cubicTo(20, top - 10, 60, top + 10, 110, top)
      ..cubicTo(160, top - 10, 200, top - 10, 250, top)
      ..cubicTo(300, top + 10, 340, top + 10, 420, top - 2);
    if (closed) {
      path
        ..lineTo(420, bottom)
        ..lineTo(-30, bottom)
        ..close();
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ease = AppEasing.inOut;
    final height = size.height / scale;
    canvas
      ..save()
      ..scale(scale);
    if (layer == _Layer.front) {
      canvas
        ..translate(AppNight.driftFrontBy * ease.transform(front.value), 0)
        ..drawPath(
          _wave(frontTop + drop, closed: true, bottom: height),
          Paint()..color = night.waveFront,
        )
        ..drawPath(
          _wave(frontTop + drop, closed: false),
          Paint()
            ..color = AppNight.crest
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        )
        ..restore();
      return;
    }
    final sky = Rect.fromLTWH(0, 0, AppNight.width, height);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [night.sky, night.skyBottom],
        ).createShader(sky),
    );

    if (night == AppNight.day) {
      canvas.drawCircle(Offset(342, 100 + drop), 16, Paint()..color = AppScene.sun);
    } else {
      for (final (x, y, r, opacity) in _stars) {
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = AppNight.star.withValues(alpha: opacity),
        );
      }
      // Crescent moon: a full disc, then the sky bites into it.
      canvas
        ..drawCircle(Offset(334, 104 + drop), 12, Paint()..color = AppNight.star)
        ..drawCircle(Offset(339, 100 + drop), 11, Paint()..color = night.sky);
    }

    // Dashed arc across the sky.
    final arc = Path()
      ..moveTo(30, 60)
      ..cubicTo(120, 20, 250, 20, 360, 62);
    final dash = Paint()
      ..color = AppNight.arc
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final metric in arc.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 4), dash);
      }
    }

    canvas
      ..save()
      ..translate(AppNight.driftBackBy * ease.transform(back.value), 0)
      ..drawPath(
        _wave(backTop + drop, closed: true, bottom: height),
        Paint()..color = night.waveBack,
      )
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      oldDelegate.night != night ||
      oldDelegate.scale != scale ||
      oldDelegate.layer != layer ||
      oldDelegate.drop != drop;
}

/// Life under the water, over the front wave: soft light from the surface, fish swimming across
/// and bubbles rising, all on one loop ([AppNight.lifeLoop]) so it repeats without a jump. With
/// animations off it stands still at the loop's start.
class _LifePainter extends CustomPainter {
  _LifePainter({required this.scale, required this.water, required this.loop})
    : super(repaint: loop);

  final double scale;

  /// The water's top on the board (the front wave).
  final double water;
  final Animation<double> loop;

  // x, radius, rises per loop, phase.
  static const _bubbles = [
    (36.0, 3.0, 3, 0.10),
    (64.0, 2.0, 4, 0.55),
    (96.0, 4.0, 3, 0.80),
    (140.0, 2.5, 5, 0.30),
    (178.0, 3.5, 3, 0.65),
    (232.0, 2.0, 4, 0.05),
    (288.0, 3.0, 5, 0.45),
    (330.0, 4.0, 3, 0.25),
    (362.0, 2.5, 4, 0.90),
  ];

  // Depth under the surface, length, laps per loop (the sign is the way it swims), phase, orange.
  static const _fish = [
    (30.0, 20.0, 1, 0.20, false),
    (64.0, 14.0, -2, 0.60, true),
    (104.0, 24.0, 1, 0.75, false),
    (150.0, 16.0, -1, 0.35, false),
  ];

  static double _wave(double turns) => math.sin(turns * 2 * math.pi);

  @override
  void paint(Canvas canvas, Size size) {
    final height = size.height / scale;
    final depth = height - water;
    if (depth < 24) return;
    final t = loop.value;
    canvas
      ..save()
      ..scale(scale)
      ..clipRect(Rect.fromLTWH(0, water + 4, AppNight.width, depth));

    // Light from the surface, three slanted beams swaying slowly and fading with depth.
    final beamDepth = math.min(depth, 220.0);
    for (var i = 0; i < 3; i++) {
      final x = 60.0 + i * 130;
      final sway = _wave(t * 2 + i / 3) * 10;
      final alpha = 0.09 + 0.04 * _wave(t * 3 + i * 0.4);
      canvas.drawPath(
        Path()
          ..moveTo(x - 10, water)
          ..lineTo(x + 14, water)
          ..lineTo(x + 44 + sway, water + beamDepth)
          ..lineTo(x + sway, water + beamDepth)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppNight.lifeLight.withValues(alpha: alpha),
              AppNight.lifeLight.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(x - 10, water, 60, beamDepth)),
      );
    }

    for (final (under, length, laps, phase, orange) in _fish) {
      final y = water + under;
      if (y > height - 10) continue;
      final across = (t * laps.abs() + phase) % 1;
      final right = laps > 0;
      final x = right ? -40 + across * 480 : 440 - across * 480;
      _drawFish(
        canvas,
        Offset(x, y + _wave(t * 6 + phase) * 2),
        length,
        facing: right ? 1 : -1,
        wiggle: _wave(t * 30 + phase) * 0.3,
        colour: orange ? AppNight.fishBright : AppNight.fish,
      );
    }

    for (final (x, radius, rises, phase) in _bubbles) {
      final up = (t * rises + phase) % 1;
      final y = height - up * (depth - 6);
      // Fade in from the deep and out at the surface.
      final fade = math.min(1.0, math.min(up / 0.15, (1 - up) / 0.15));
      final at = Offset(x + _wave(t * rises * 3 + phase) * 3, y);
      canvas
        ..drawCircle(
          at,
          radius,
          Paint()
            ..color = AppNight.lifeLight.withValues(alpha: 0.5 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        )
        ..drawCircle(
          at.translate(-radius * 0.35, -radius * 0.35),
          radius * 0.3,
          Paint()..color = AppNight.lifeLight.withValues(alpha: 0.6 * fade),
        );
    }
    canvas.restore();
  }

  void _drawFish(
    Canvas canvas,
    Offset at,
    double length, {
    required double facing,
    required double wiggle,
    required Color colour,
  }) {
    final paint = Paint()..color = colour;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(facing, 1)
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: length, height: length * 0.5), paint)
      ..drawPath(
        Path()
          ..moveTo(-length * 0.4, 0)
          ..lineTo(-length * 0.75, -length * (0.25 + wiggle * 0.3))
          ..lineTo(-length * 0.75, length * (0.25 - wiggle * 0.3))
          ..close(),
        paint,
      )
      ..drawCircle(
        Offset(length * 0.24, -length * 0.05),
        length * 0.05,
        Paint()..color = AppNight.fishEye,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LifePainter oldDelegate) =>
      oldDelegate.scale != scale || oldDelegate.water != water || oldDelegate.loop != loop;
}
