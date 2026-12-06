// 5.1 The sea band (specs 027 and 028, Main and Login boards): a night sky with stars and a moon,
// or by day a blue sky with the sun; a dashed arc and two drifting waves, with an optional Gret
// and controls on top. The page's rounded sheet overlaps its bottom from AppNight.sheetTop. Waves
// stand still with animations removed.
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class SeaBand extends StatefulWidget {
  const SeaBand({this.day = false, this.gret, this.overlay, super.key});

  /// The day sea; false draws the night sea of the current mode.
  final bool day;

  /// Placed where the boards put Gret (scaled with the width).
  final Widget? gret;

  /// Controls over the sky (logo, bell, back button…), filling the band.
  final Widget? overlay;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
  }

  @override
  void dispose() {
    _back.dispose();
    _front.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.day ? AppNight.day : AppNight.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = width / AppNight.width;
        return SizedBox(
          width: width,
          height: AppNight.height * scale,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _BandPainter(night: night, scale: scale, back: _back, front: _front),
                    ),
                  ),
                ),
              ),
              if (widget.gret != null)
                Positioned(
                  left: AppNight.gretLeft * scale,
                  top: AppNight.gretTop * scale,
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
                      layer: _Layer.front,
                    ),
                  ),
                ),
              ),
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
    this.layer = _Layer.sky,
  }) : super(repaint: layer == _Layer.sky ? back : front);

  final _Layer layer;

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

  Path _wave(double top, {required bool closed}) {
    // One wave of the board: a soft S-curve repeated across, from x −30 to 420.
    final path = Path()
      ..moveTo(-30, top)
      ..cubicTo(20, top - 10, 60, top + 10, 110, top)
      ..cubicTo(160, top - 10, 200, top - 10, 250, top)
      ..cubicTo(300, top + 10, 340, top + 10, 420, top - 2);
    if (closed) {
      path
        ..lineTo(420, AppNight.height)
        ..lineTo(-30, AppNight.height)
        ..close();
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ease = AppEasing.inOut;
    canvas
      ..save()
      ..scale(scale);
    if (layer == _Layer.front) {
      canvas
        ..translate(AppNight.driftFrontBy * ease.transform(front.value), 0)
        ..drawPath(_wave(154, closed: true), Paint()..color = night.waveFront)
        ..drawPath(
          _wave(154, closed: false),
          Paint()
            ..color = AppNight.crest
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        )
        ..restore();
      return;
    }
    const sky = Rect.fromLTWH(0, 0, AppNight.width, AppNight.height);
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
      canvas.drawCircle(const Offset(342, 100), 16, Paint()..color = AppScene.sun);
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
        ..drawCircle(const Offset(334, 104), 12, Paint()..color = AppNight.star)
        ..drawCircle(const Offset(339, 100), 11, Paint()..color = night.sky);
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
      ..drawPath(_wave(138, closed: true), Paint()..color = night.waveBack)
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      oldDelegate.night != night || oldDelegate.scale != scale || oldDelegate.layer != layer;
}
