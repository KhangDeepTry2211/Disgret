// 5.3 Màn chờ (spec 011, restyled in spec 027 after the Splash boards; lead's choice after the
// review, 2026-12-06: "Gret lặn vào biển"): after the system splash, the same navy night sea in
// both modes, so nothing flashes. The DisGret logo rises from the middle where the system splash
// leaves it, the sea comes up, Gret leaps out of the water with a splash, the name, tagline and a
// loading line with bubbles arrive, all for AppMotion.launch; then the screen dives into the app
// (grows a little as it fades). With "remove animations" on, everything shows in place and the
// screen goes after the same time. It lives above the router, so it shows once per cold start.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../providers/launch_providers.dart';
import '../theme/app_theme.dart';
import 'mascot/gret_view.dart';
import 'ui/disgret_mark.dart';

enum _Stage { showing, fading, gone }

class LaunchOverlay extends ConsumerStatefulWidget {
  const LaunchOverlay({required this.child, super.key});

  /// The app (the router's screens) under the launch screen.
  final Widget child;

  /// Keys of the launch screen itself, the water splashing as Gret breaks through and the loading
  /// bubbles, for tests.
  static const Key sceneKey = ValueKey('launch-scene');
  static const Key splashKey = ValueKey('launch-splash');
  static const Key bubblesKey = ValueKey('launch-bubbles');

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
  bool _shown = false;
  bool _started = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!ref.read(launchScreenProvider)) return;
    _stage = _Stage.showing;
    // Hold still, logo where the system splash leaves it, until the first frame is really on
    // screen (the system splash stays until then; on a cold start that can be a second after the
    // first frame is built), then a beat more while the system splash fades out. Only then count,
    // so the student sees the whole leap. A phone that never says so still gets in, after the cap.
    _timer = Timer(AppLaunch.shownWaitCap, _onScreen);
    ref.read(launchShownProvider).then((_) => _onScreen());
  }

  void _onScreen() {
    if (!mounted || _shown) return;
    _shown = true;
    _timer?.cancel();
    _timer = Timer(AppLaunch.handoff, _start);
  }

  void _start() {
    if (!mounted) return;
    _started = true;
    if (!_animationsOff) _swim.forward();
    _timer = Timer(AppMotion.launch, () {
      if (!mounted) return;
      // Without animations the screen simply goes; otherwise it dives in for launchFade.
      setState(() => _stage = _animationsOff ? _Stage.gone : _Stage.fading);
      ref.read(launchDoneProvider.notifier).finish();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsOff = MediaQuery.disableAnimationsOf(context);
    if (_animationsOff) {
      _swim.stop();
    } else if (_started && _stage == _Stage.showing && !_swim.isAnimating && !_swim.isCompleted) {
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
    final fading = _stage == _Stage.fading;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_stage != _Stage.gone)
          // While diving in, taps already reach the app underneath.
          IgnorePointer(
            ignoring: fading,
            child: AnimatedOpacity(
              opacity: fading ? 0 : 1,
              duration: AppMotion.launchFade,
              onEnd: () {
                if (mounted && _stage == _Stage.fading) setState(() => _stage = _Stage.gone);
              },
              child: AnimatedScale(
                scale: fading ? AppLaunch.diveScale : 1,
                duration: AppMotion.launchFade,
                curve: AppEasing.out,
                child: AbsorbPointer(
                  child: BlockSemantics(
                    // Light status bar icons over the night sea, whatever the app's mode.
                    child: AnnotatedRegion<SystemUiOverlayStyle>(
                      value: SystemUiOverlayStyle.light,
                      child: _LaunchScene(
                        key: LaunchOverlay.sceneKey,
                        swim: _swim,
                        still: _animationsOff,
                      ),
                    ),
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
    const look = AppLaunch.sea;
    final text = Theme.of(context).textTheme;
    return Material(
      color: look.sky.last,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final scale = size.width / AppLaunch.boardWidth;
          // Vertical places follow the board, measured from the top (logo, Gret) or the bottom
          // (sea, pill), so short screens keep both ends in view.
          final yScale = size.height / AppLaunch.boardHeight;
          final logoSize = AppLaunch.logo * scale;
          return AnimatedBuilder(
            animation: swim,
            builder: (context, _) {
              double at(Interval part) => still ? 1 : part.transform(swim.value);
              final logo = at(AppLaunch.logoRise);
              final sea = at(AppLaunch.seaIn);
              final leap = at(AppLaunch.gretLeap);
              final splash = still ? 0.0 : AppLaunch.splash.transform(swim.value);
              final words = at(AppLaunch.textIn);
              final bobs = still ? 0.0 : swim.value * AppLaunch.bubbleBobs;

              // The logo leaves the middle, where the system splash showed it, for its place.
              final logoTop = lerpDouble(
                size.height / 2 - logoSize / 2,
                AppLaunch.logoTop * yScale,
                logo,
              )!;
              // Gret starts under the water, leaps over its place and settles on the sea.
              final gretDrop =
                  ((1 - leap) * AppLaunch.gretDive - math.sin(math.pi * leap) * AppLaunch.gretHop) *
                  scale;
              final seaDrop = AppLaunch.seaRise * (1 - sea);
              final water = size.height - (AppLaunch.boardHeight - AppLaunch.waterLine) * scale;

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
                      painter: _SeaPainter(look: look, scale: scale, drop: seaDrop, front: false),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: logoTop,
                      child: Column(
                        children: [
                          Transform.scale(
                            scale: lerpDouble(AppLaunch.systemSplashMark / logoSize, 1, logo),
                            child: DisGretMark(size: logoSize, ring: look.ring, mark: look.mark),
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
                      top: AppLaunch.gretTop * yScale + gretDrop,
                      child: Opacity(
                        // Out of sight under the water until it comes up.
                        opacity: (leap * 5).clamp(0.0, 1.0),
                        child: Center(
                          child: GretView(
                            state: GretState.happy,
                            width: AppLaunch.gret * scale,
                            bob: false,
                          ),
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _SeaPainter(look: look, scale: scale, drop: seaDrop, front: true),
                    ),
                    if (splash > 0 && splash < 1)
                      CustomPaint(
                        key: LaunchOverlay.splashKey,
                        painter: _SplashPainter(
                          at: Offset(size.width / 2, water + seaDrop),
                          scale: scale,
                          progress: splash,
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
                              border: Border.all(color: look.track),
                            ),
                            child: Row(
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
                                const SizedBox(width: AppSpacing.sm),
                                _Bubbles(key: LaunchOverlay.bubblesKey, phase: bobs),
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

/// Three small bubbles after the loading line, bobbing one after another.
class _Bubbles extends StatelessWidget {
  const _Bubbles({required this.phase, super.key});

  /// Bobs so far; each bubble follows the one before it a little later.
  final double phase;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Transform.translate(
            offset: Offset(
              0,
              -AppLaunch.bubbleLift * math.max(0, math.sin((phase - i * 0.2) * 2 * math.pi)),
            ),
            child: Container(
              width: AppLaunch.bubbleSize,
              height: AppLaunch.bubbleSize,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppLaunch.bubble.withValues(alpha: 0.35),
                border: Border.all(color: AppLaunch.bubble, width: 1.2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stars and the back wave ([front] false), or the front wave with its crest, which Gret comes up
/// through ([front] true); the waves sit [drop] lower while the sea comes up.
class _SeaPainter extends CustomPainter {
  _SeaPainter({required this.look, required this.scale, required this.drop, required this.front});

  final AppLaunch look;
  final double scale;
  final double drop;
  final bool front;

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
    if (!front) {
      final star = Paint()..color = AppNight.star.withValues(alpha: 0.8);
      for (final (x, y, r) in _stars) {
        canvas.drawCircle(Offset(x * scale, y * scale), r, star);
      }
    }
    // Waves keep their distance from the bottom edge of the board.
    canvas
      ..save()
      ..translate(0, size.height - AppLaunch.boardHeight * scale + drop)
      ..scale(scale);
    if (front) {
      canvas
        ..drawPath(_wave(AppLaunch.waterLine, closed: true), Paint()..color = look.waveFront)
        ..drawPath(
          _wave(AppLaunch.waterLine, closed: false),
          Paint()
            ..color = AppLaunch.crest
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    } else {
      canvas.drawPath(_wave(612, closed: true), Paint()..color = look.waveBack);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SeaPainter oldDelegate) =>
      oldDelegate.drop != drop ||
      oldDelegate.look != look ||
      oldDelegate.scale != scale ||
      oldDelegate.front != front;
}

/// The water splashing as Gret breaks through at [at]: drops of foam flying up and falling back,
/// and a ripple spreading on the water, fading as [progress] goes from 0 to 1.
class _SplashPainter extends CustomPainter {
  _SplashPainter({required this.at, required this.scale, required this.progress});

  final Offset at;
  final double scale;
  final double progress;

  // Each drop: sideways direction and launch speed (board units).
  static const _drops = [
    (-0.9, 1.0),
    (-0.55, 1.25),
    (-0.2, 1.4),
    (0.2, 1.35),
    (0.55, 1.2),
    (0.9, 0.95),
    (-0.35, 0.8),
    (0.4, 0.75),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = progress;
    final fade = 1 - s;
    canvas.drawOval(
      Rect.fromCenter(center: at, width: (40 + 120 * s) * scale, height: (8 + 18 * s) * scale),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale
        ..color = AppLaunch.foam.withValues(alpha: 0.7 * fade),
    );
    final foam = Paint()..color = AppLaunch.foam.withValues(alpha: fade);
    for (final (side, speed) in _drops) {
      final drop = Offset(side * 70 * s, -200 * speed * s + 220 * s * s) * scale;
      canvas.drawCircle(at + drop, (5 - 2 * s) * scale, foam);
    }
  }

  @override
  bool shouldRepaint(_SplashPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.at != at || oldDelegate.scale != scale;
}
