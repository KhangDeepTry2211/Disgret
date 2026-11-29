// 5.3 Màn chờ (spec 011, restyled in spec 027 after the Splash boards): after the system splash,
// the sky of the current mode shows the DisGret ring drawing itself, the name and tagline, Gret
// rising from the sea and a short loading pill, for AppMotion.launch; then the screen fades into
// the app. With "remove animations" on, everything shows in place and the screen goes after the
// same time. It lives above the router, so it shows once per cold start.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mascot_mood.dart';
import '../l10n/app_strings.dart';
import '../providers/launch_providers.dart';
import '../theme/app_theme.dart';
import 'mascot/gret_svg.dart';

enum _Stage { showing, fading, gone }

class LaunchOverlay extends ConsumerStatefulWidget {
  const LaunchOverlay({required this.child, super.key});

  /// The app (the router's screens) under the launch screen.
  final Widget child;

  /// Key of the launch screen itself, for tests.
  static const Key sceneKey = ValueKey('launch-scene');

  @override
  ConsumerState<LaunchOverlay> createState() => _LaunchOverlayState();
}

class _LaunchOverlayState extends ConsumerState<LaunchOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _swim = AnimationController(
    vsync: this,
    duration: AppMotion.launch,
  );
  _Stage _stage = _Stage.gone;
  bool _animationsOff = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!ref.read(launchScreenProvider)) return;
    _stage = _Stage.showing;
    // Count from the first frame on screen: the first frame of a cold start can take a while
    // (much longer in debug builds), and the student should still see the whole swim.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(AppMotion.launch, () {
        if (!mounted) return;
        // Without animations the screen simply goes; otherwise it fades for launchFade.
        setState(() => _stage = _animationsOff ? _Stage.gone : _Stage.fading);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsOff = MediaQuery.disableAnimationsOf(context);
    if (_animationsOff) {
      _swim.stop();
    } else if (_stage == _Stage.showing && !_swim.isAnimating && !_swim.isCompleted) {
      _swim.forward();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _swim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_stage != _Stage.gone)
          // While fading, taps already reach the app underneath.
          IgnorePointer(
            ignoring: _stage == _Stage.fading,
            child: AnimatedOpacity(
              opacity: _stage == _Stage.fading ? 0 : 1,
              duration: AppMotion.launchFade,
              onEnd: () {
                if (mounted && _stage == _Stage.fading) setState(() => _stage = _Stage.gone);
              },
              child: AbsorbPointer(
                child: BlockSemantics(
                  child: _LaunchScene(
                    key: LaunchOverlay.sceneKey,
                    swim: _swim,
                    still: _animationsOff,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LaunchScene extends StatelessWidget {
  const _LaunchScene({required this.swim, required this.still, super.key});

  final Animation<double> swim;

  /// Animations removed: everything shows in its final place at once.
  final bool still;

  @override
  Widget build(BuildContext context) {
    final look = AppLaunch.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      color: look.sky.last,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = box.maxWidth / AppLaunch.boardWidth;
          // Vertical positions follow the board, measured from the top (logo, Gret) or the bottom
          // (sea, pill), so short screens keep both ends in view.
          final yScale = box.maxHeight / AppLaunch.boardHeight;
          return AnimatedBuilder(
            animation: swim,
            builder: (context, _) {
              double at(Interval part) => still ? 1 : part.transform(swim.value);
              final ring = at(AppLaunch.ringIn);
              final mark = at(AppLaunch.markIn);
              final sea = at(AppLaunch.seaIn);
              final gret = at(AppLaunch.gretIn);
              final words = at(AppLaunch.textIn);
              final bar = still ? 1.0 : AppLaunch.barFill.transform(swim.value);
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: look.sky,
                    stops: AppLaunch.skyStops,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _SeaPainter(look: look, scale: scale, rise: 1 - sea),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: AppLaunch.logoTop * yScale,
                      child: Column(
                        children: [
                          SizedBox.square(
                            dimension: AppLaunch.logo * scale,
                            child: CustomPaint(
                              painter: _RingPainter(look: look, draw: ring, mark: mark),
                            ),
                          ),
                          Opacity(
                            opacity: words,
                            child: Transform.translate(
                              offset: Offset(0, AppLaunch.textRise * (1 - words)),
                              child: Column(
                                children: [
                                  Text(
                                    AppStrings.appName,
                                    style: text.displaySmall?.copyWith(
                                      color: look.title,
                                      fontSize: AppLaunch.titleSize,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs + 2),
                                  Text(
                                    AppStrings.launchTagline,
                                    style: text.titleMedium?.copyWith(
                                      color: look.tagline,
                                      fontSize: AppLaunch.taglineSize,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: AppLaunch.gretTop * yScale,
                      child: Opacity(
                        opacity: gret,
                        child: Transform.translate(
                          offset: Offset(0, AppLaunch.gretRise * (1 - gret)),
                          child: Center(
                            child: GretSvg(
                              mood: MascotMood.happy,
                              width: AppLaunch.gret * scale,
                              bob: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: AppLaunch.pillBottom * yScale,
                      child: Opacity(
                        opacity: words,
                        child: Center(
                          child: Container(
                            width: AppLaunch.pillWidth,
                            height: AppLaunch.pillHeight,
                            decoration: BoxDecoration(
                              color: look.pill,
                              borderRadius: AppRadius.pillBorder,
                              border: Border.all(color: AppLaunch.pillEdge),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  AppStrings.launchLine,
                                  style: text.labelLarge?.copyWith(
                                    color: look.title,
                                    fontSize: AppLaunch.pillText,
                                    fontWeight: FontWeight.w800,
                                    fontVariations: const [FontVariation.weight(800)],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Container(
                                  width: AppLaunch.barWidth,
                                  height: AppLaunch.barHeight,
                                  decoration: BoxDecoration(
                                    color: look.track,
                                    borderRadius: AppRadius.pillBorder,
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: 0.04 + 0.96 * bar,
                                    heightFactor: 1,
                                    child: const DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: AppRadius.pillBorder,
                                        gradient: LinearGradient(colors: AppLaunch.bar),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Stars (night only) and two waves at the bottom; the waves rise into place by [rise] (1 = low).
class _SeaPainter extends CustomPainter {
  _SeaPainter({required this.look, required this.scale, required this.rise});

  final AppLaunch look;
  final double scale;
  final double rise;

  static const _stars = [
    (64.0, 92.0, 1.6),
    (210.0, 48.0, 1.4),
    (320.0, 64.0, 1.6),
    (348.0, 168.0, 1.4),
    (36.0, 220.0, 1.2),
  ];

  Path _wave(double top, {required bool closed}) {
    final path = Path()
      ..moveTo(-60, top)
      ..cubicTo(25, top - 20, 105, top + 20, 195, top)
      ..cubicTo(285, top - 20, 355, top - 20, 450, top);
    if (closed) {
      path
        ..lineTo(450, AppLaunch.boardHeight)
        ..lineTo(-60, AppLaunch.boardHeight)
        ..close();
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (look.stars) {
      final star = Paint()..color = AppNight.star.withValues(alpha: 0.8);
      for (final (x, y, r) in _stars) {
        canvas.drawCircle(Offset(x * scale, y * scale), r, star);
      }
    }
    // Waves keep their distance from the bottom edge of the board.
    canvas
      ..save()
      ..translate(0, size.height - AppLaunch.boardHeight * scale + AppLaunch.seaRise * rise)
      ..scale(scale)
      ..drawPath(_wave(612, closed: true), Paint()..color = look.waveBack)
      ..drawPath(_wave(676, closed: true), Paint()..color = look.waveFront)
      ..drawPath(
        _wave(676, closed: false),
        Paint()
          ..color = AppLaunch.crest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SeaPainter oldDelegate) =>
      oldDelegate.rise != rise || oldDelegate.look != look || oldDelegate.scale != scale;
}

/// The DisGret mark: a ring that draws itself ([draw] 0–1, spinning into place) around a "D"
/// that pops in ([mark] 0–1, from 0.88 scale). Board geometry: 120 × 120, ring radius 36.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.look, required this.draw, required this.mark});

  final AppLaunch look;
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
        ..color = look.ring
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
        ..drawPath(d, Paint()..color = look.mark.withValues(alpha: mark));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.draw != draw || oldDelegate.mark != mark || oldDelegate.look != look;
}
