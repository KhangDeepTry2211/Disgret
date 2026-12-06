// 5.3 The four environments of the Nov 2026 redesign (spec 028, Environments board): day sea, night
// sea, café and misty forest, painted by code (no bitmap). Each is a 270 × 300 scene scaled to
// cover its parent, bottom-aligned so the ground always shows. Only a background layer moves
// (waves, steam, mist), on a loop of at most 6 s, and nothing moves with animations removed.
// Text and buttons placed on a scene should sit on glass (board rule).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Which environment to draw.
enum SceneKind { daySea, nightSea, cafe, forest }

class EnvironmentScene extends StatefulWidget {
  const EnvironmentScene({required this.kind, this.child, super.key});

  final SceneKind kind;

  /// Drawn over the scene, filling it.
  final Widget? child;

  @override
  State<EnvironmentScene> createState() => _EnvironmentSceneState();
}

class _EnvironmentSceneState extends State<EnvironmentScene> with SingleTickerProviderStateMixin {
  /// One way of the back-and-forth loop; there and back takes [AppScene.loop].
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: AppScene.loop ~/ 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _motion
        ..stop()
        ..value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: RepaintBoundary(
              child: ClipRect(
                child: CustomPaint(
                  painter: ScenePainter(kind: widget.kind, motion: _motion),
                ),
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// Paints one [SceneKind] in the board's coordinates.
class ScenePainter extends CustomPainter {
  ScenePainter({required this.kind, required this.motion}) : super(repaint: motion);

  final SceneKind kind;

  /// 0 to 1 and back.
  final Animation<double> motion;

  /// -1 to 1, eased.
  double get _sway => AppEasing.inOut.transform(motion.value) * 2 - 1;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final page = Offset.zero & size;
    final sky = switch (kind) {
      SceneKind.daySea => AppScene.daySky,
      SceneKind.nightSea => AppScene.nightSky,
      SceneKind.cafe => AppScene.cafeSky,
      SceneKind.forest => AppScene.forestSky,
    };
    canvas.drawRect(page, Paint()..shader = sky.createShader(page));

    final scale = math.max(size.width / AppScene.width, size.height / AppScene.height);
    canvas
      ..save()
      ..translate((size.width - AppScene.width * scale) / 2, size.height - AppScene.height * scale)
      ..scale(scale);
    switch (kind) {
      case SceneKind.daySea:
        _daySea(canvas);
      case SceneKind.nightSea:
        _nightSea(canvas);
      case SceneKind.cafe:
        _cafe(canvas);
      case SceneKind.forest:
        _forest(canvas);
    }
    canvas.restore();
  }

  static Paint _fill(Color colour) => Paint()..color = colour;

  static Paint _line(Color colour, double width) => Paint()
    ..color = colour
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  /// One board wave from x 0 to 270, run a little past both sides so it can drift.
  void _wave(
    Canvas canvas,
    Color colour, {
    required double y,
    required Offset c1,
    required Offset c2,
    required Offset middle,
    required Offset c3,
    required double drift,
  }) {
    const spare = AppScene.drift * 2;
    final path = Path()
      ..moveTo(-spare, y)
      ..lineTo(0, y)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, middle.dx, middle.dy)
      // The board's "S": the first control point mirrors c2.
      ..cubicTo(2 * middle.dx - c2.dx, 2 * middle.dy - c2.dy, c3.dx, c3.dy, AppScene.width, y)
      ..lineTo(AppScene.width + spare, y)
      ..lineTo(AppScene.width + spare, AppScene.height)
      ..lineTo(-spare, AppScene.height)
      ..close();
    canvas
      ..save()
      ..translate(drift, 0)
      ..drawPath(path, _fill(colour))
      ..restore();
  }

  void _daySea(Canvas canvas) {
    canvas.drawCircle(const Offset(208, 62), 24, _fill(AppScene.sun));
    _wave(
      canvas,
      AppScene.dayWaveBack,
      y: 178,
      c1: const Offset(40, 166),
      c2: const Offset(80, 190),
      middle: const Offset(130, 178),
      c3: const Offset(230, 166),
      drift: _sway * AppScene.drift,
    );
    _wave(
      canvas,
      AppScene.dayWaveFront,
      y: 214,
      c1: const Offset(50, 202),
      c2: const Offset(90, 226),
      middle: const Offset(140, 214),
      c3: const Offset(230, 204),
      drift: -_sway * AppScene.drift,
    );
  }

  void _nightSea(Canvas canvas) {
    // A crescent: the moon, then a bite of sky.
    canvas
      ..drawCircle(const Offset(60, 56), 20, _fill(AppScene.moon))
      ..drawCircle(const Offset(68, 50), 18, _fill(AppScene.nightSkyTop));
    for (final (x, y, r) in const [
      (150.0, 40.0, 1.8),
      (196.0, 74.0, 1.4),
      (116.0, 90.0, 1.4),
      (230.0, 36.0, 1.8),
    ]) {
      canvas.drawCircle(Offset(x, y), r, _fill(AppScene.star));
    }
    _wave(
      canvas,
      AppScene.nightWaveBack,
      y: 188,
      c1: const Offset(40, 176),
      c2: const Offset(80, 198),
      middle: const Offset(130, 188),
      c3: const Offset(230, 176),
      drift: _sway * AppScene.drift,
    );
    _wave(
      canvas,
      AppScene.nightWaveFront,
      y: 224,
      c1: const Offset(50, 212),
      c2: const Offset(90, 236),
      middle: const Offset(140, 224),
      c3: const Offset(230, 214),
      drift: -_sway * AppScene.drift,
    );
    canvas
      ..drawCircle(const Offset(40, 262), 4, _fill(AppScene.glow))
      ..drawCircle(const Offset(216, 250), 3, _fill(AppScene.glow));
  }

  void _cafe(Canvas canvas) {
    canvas
      ..drawRRect(
        RRect.fromLTRBR(26, 34, 112, 130, const Radius.circular(14)),
        _fill(AppScene.window),
      )
      ..drawLine(const Offset(69, 34), const Offset(69, 130), _line(AppScene.frame, 5))
      ..drawLine(const Offset(26, 82), const Offset(112, 82), _line(AppScene.frame, 5))
      ..drawCircle(const Offset(196, 66), 22, _fill(AppScene.lamp))
      ..drawLine(const Offset(196, 8), const Offset(196, 40), _line(AppScene.wood, 3))
      ..drawPath(
        Path()
          ..moveTo(178, 40)
          ..lineTo(214, 40)
          ..lineTo(206, 58)
          ..lineTo(186, 58)
          ..close(),
        _fill(AppScene.shade),
      )
      ..drawRect(const Rect.fromLTWH(0, 206, AppScene.width, 94), _fill(AppScene.wood))
      ..drawRect(const Rect.fromLTWH(0, 206, AppScene.width, 8), _fill(AppScene.woodEdge))
      // The cup.
      ..save()
      ..translate(176, 168)
      ..drawRRect(RRect.fromLTRBR(0, 0, 40, 32, const Radius.circular(8)), _fill(AppScene.cup))
      ..drawPath(
        Path()
          ..moveTo(40, 8)
          ..quadraticBezierTo(54, 10, 40, 24),
        _line(AppScene.cup, 5),
      )
      // Steam rises and thins out.
      ..translate(0, -AppScene.steamRise * AppEasing.inOut.transform(motion.value));
    final steam = _line(
      AppScene.steam.withValues(alpha: AppScene.steam.a * (1 - motion.value / 2)),
      3,
    );
    for (final x in const [12.0, 24.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, -6)
          ..relativeQuadraticBezierTo(-5, -8, 0, -14),
        steam,
      );
    }
    canvas.restore();
  }

  /// Triangles given as (left x, base y, tip x, tip y, right x).
  static Path _trees(List<(double, double, double, double, double)> trees) {
    final path = Path();
    for (final (left, base, tipX, tipY, right) in trees) {
      path
        ..moveTo(left, base)
        ..lineTo(tipX, tipY)
        ..lineTo(right, base)
        ..close();
    }
    return path;
  }

  void _forest(Canvas canvas) {
    canvas
      ..drawCircle(const Offset(196, 60), 26, _fill(AppScene.forestSun))
      ..drawPath(
        _trees(const [(0, 170, 40, 90, 80), (50, 180, 100, 76, 150), (130, 172, 176, 100, 222)]),
        _fill(AppScene.farTrees),
      )
      ..drawPath(
        _trees(const [(0, 214, 36, 130, 72), (90, 220, 136, 116, 182), (170, 216, 214, 134, 258)]),
        _fill(AppScene.nearTrees),
      )
      ..drawRect(const Rect.fromLTWH(0, 236, AppScene.width, 64), _fill(AppScene.ground))
      ..drawRect(const Rect.fromLTWH(0, 0, AppScene.width, AppScene.height), _fill(AppScene.mist));
    // Two soft banks of mist drifting past the trees.
    final drift = _sway * AppScene.drift;
    canvas
      ..drawOval(Rect.fromLTWH(-30 + drift, 160, 200, 26), _fill(AppScene.mist))
      ..drawOval(Rect.fromLTWH(110 - drift, 198, 190, 22), _fill(AppScene.mist));
  }

  @override
  bool shouldRepaint(ScenePainter oldDelegate) => oldDelegate.kind != kind;
}
