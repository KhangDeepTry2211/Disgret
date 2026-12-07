// 3.5 DizzyView (spec 038): the lantern fish with an expression, optional accessories and the idle
// motion of the boards. Every layer moves with Transform and Opacity only. With animations turned
// off (MediaQuery.disableAnimations or [animate] false) it shows one still frame.
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'dizzy_art.dart';
import 'dizzy_expression.dart';

class DizzyView extends StatefulWidget {
  const DizzyView({
    required this.expression,
    this.accessories = const {},
    this.size = 200,
    this.animate = true,
    this.shakeOnce = false,
    super.key,
  });

  final DizzyExpression expression;
  final Set<DizzyAccessory> accessories;

  /// Width and height of the square drawing.
  final double size;

  /// False gives the still frame (used by goldens and when the student turned motion off).
  final bool animate;

  /// The angry face shakes only the first time (board WebAngry), not on every cycle.
  final bool shakeOnce;

  @override
  State<DizzyView> createState() => _DizzyViewState();
}

class _DizzyViewState extends State<DizzyView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = elapsed.inMicroseconds / 1e6);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DizzyView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  bool get _moving => widget.animate && !MediaQuery.disableAnimationsOf(context);

  void _sync() {
    if (_moving) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      if (_ticker.isActive) _ticker.stop();
      _time.value = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.expression;
    final moving = _moving;
    final angry = e == DizzyExpression.angry;
    final cheer = e == DizzyExpression.cheer;
    return Semantics(
      image: true,
      label: 'Dizzy, cá đèn lồng, đang ${e.state}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: _Layers(
            time: _time,
            moving: moving,
            size: widget.size,
            expression: e,
            accessories: widget.accessories,
            angry: angry,
            cheer: cheer,
            shakeOnce: widget.shakeOnce,
          ),
        ),
      ),
    );
  }
}

/// Keyframe helpers: the board's CSS keyframes as functions of time.
class _Motion {
  _Motion._();

  /// 0 to 1 and back, eased like `ease-in-out` over one [period].
  static double wave(double t, double period) => 0.5 - 0.5 * math.cos(2 * math.pi * t / period);

  /// CSS `alternate`: runs from 0 to 1 in [leg] seconds, then back.
  static double alternate(double t, double leg) => wave(t, leg * 2);

  static double lerp(double a, double b, double x) => a + (b - a) * x;

  /// Phase 0 to 1 inside one [period] (with an optional [delay]).
  static double phase(double t, double period, [double delay = 0]) {
    final x = (t - delay) / period;
    return x - x.floorToDouble();
  }

  /// Blink: closed (scaleY .08) around 94% of 4.6 s.
  static double blink(double t) {
    final p = phase(t, 4.6);
    if (p < .91 || p >= .97) return 1;
    if (p < .94) return lerp(1, .08, (p - .91) / .03);
    return lerp(.08, 1, (p - .94) / .03);
  }

  /// Shake of the angry face: quick left-right in the first 26% of 2.6 s.
  static double shake(double t) {
    final p = phase(t, 2.6);
    const keys = <(double, double)>[
      (0, 0),
      (.03, -3),
      (.06, 3),
      (.09, -3),
      (.12, 3),
      (.15, -2),
      (.18, 2),
      (.22, -1),
      (.26, 0),
      (1, 0),
    ];
    for (var i = 1; i < keys.length; i++) {
      if (p <= keys[i].$1) {
        final (p0, v0) = keys[i - 1];
        final (p1, v1) = keys[i];
        return lerp(v0, v1, (p - p0) / (p1 - p0));
      }
    }
    return 0;
  }

  /// The cheerful hop (1.1 s): a squash, a jump, a landing.
  static ({double dy, double scaleY}) hop(double t) {
    final p = phase(t, 1.1);
    const keys = <(double, double, double)>[
      (0, 0, 1),
      (.12, 2, .96),
      (.38, -16, 1.03),
      (.62, 0, 1),
      (1, 0, 1),
    ];
    for (var i = 1; i < keys.length; i++) {
      if (p <= keys[i].$1) {
        final a = keys[i - 1];
        final b = keys[i];
        final x = (p - a.$1) / (b.$1 - a.$1);
        return (dy: lerp(a.$2, b.$2, x), scaleY: lerp(a.$3, b.$3, x));
      }
    }
    return (dy: 0, scaleY: 1);
  }
}

class _Layers extends StatelessWidget {
  const _Layers({
    required this.time,
    required this.moving,
    required this.size,
    required this.expression,
    required this.accessories,
    required this.angry,
    required this.cheer,
    required this.shakeOnce,
  });

  final bool shakeOnce;
  final ValueNotifier<double> time;
  final bool moving;
  final double size;
  final DizzyExpression expression;
  final Set<DizzyAccessory> accessories;
  final bool angry;
  final bool cheer;

  /// Position of a point of the 130 x 130 drawing as a [Alignment].
  Alignment _at(double x, double y) => Alignment(x / 65 - 1, y / 65 - 1);

  /// The lantern's glow reaches past the top of the box, so drawing outside it is allowed.
  Widget _svg(String data) => SvgPicture.string(
    data,
    width: size,
    height: size,
    allowDrawingOutsideViewBox: true,
    excludeFromSemantics: true,
  );

  /// A layer whose transform is computed from the clock.
  Widget _layer(String data, Widget Function(Widget child, double t) wrap) {
    final child = _svg(data);
    if (!moving) return wrap(child, 0);
    return ListenableBuilder(
      listenable: time,
      builder: (context, _) => wrap(child, time.value),
      child: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = size / 130;
    final tailLeg = angry ? .45 : 2.0;
    final layers = <Widget>[
      // Glow, lamp and tail sit behind the body.
      _layer(DizzyArt.glow(expression), (child, t) {
        final opacity = _Motion.lerp(.65, 1, _Motion.wave(t, 2.2));
        return Opacity(opacity: moving ? opacity : 1, child: child);
      }),
      _layer(DizzyArt.lamp(expression), (child, t) {
        final angle = _Motion.lerp(-5, 7, _Motion.alternate(t, 2.8)) * math.pi / 180;
        return Transform.rotate(angle: moving ? angle : 0, alignment: _at(64, 46), child: child);
      }),
      _layer(DizzyArt.tail(), (child, t) {
        final angle = _Motion.lerp(-8, 6, _Motion.alternate(t, tailLeg)) * math.pi / 180;
        return Transform.rotate(angle: moving ? angle : 0, alignment: _at(36, 78), child: child);
      }),
      _svg(DizzyArt.body(expression)),
      if (DizzyArt.blinks(expression))
        _layer(DizzyArt.eyes(expression), (child, t) {
          return Transform.scale(
            scaleY: moving ? _Motion.blink(t) : 1,
            alignment: _at(65, 70),
            child: child,
          );
        })
      else
        _svg(DizzyArt.eyes(expression)),
      _svg(DizzyArt.face(expression)),
      ..._extras(s),
      for (final a in DizzyAccessory.values)
        if (accessories.contains(a))
          _svg(DizzyArt.accessory(a, dark: Theme.of(context).brightness == Brightness.dark)),
    ];
    // The whole figure floats; the angry one also shakes, the cheerful one hops.
    final figure = Stack(clipBehavior: Clip.none, children: layers);
    if (!moving) return figure;
    return ListenableBuilder(
      listenable: time,
      child: figure,
      builder: (context, child) {
        final t = time.value;
        var dy = -4 * _Motion.wave(t, 3.4);
        var dx = 0.0;
        var scaleY = 1.0;
        if (angry && (!shakeOnce || t < 2.6)) dx = _Motion.shake(t);
        if (cheer) {
          final hop = _Motion.hop(t);
          dy = hop.dy;
          scaleY = hop.scaleY;
        }
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translateByDouble(dx * s, dy * s, 0, 1)
            ..scaleByDouble(1, scaleY, 1, 1),
          child: child,
        );
      },
    );
  }

  List<Widget> _extras(double s) {
    final still = !moving;
    switch (expression) {
      case DizzyExpression.surprised:
        return [_svg(DizzyArt.surpriseLines())];
      case DizzyExpression.annoyed:
        return [
          _layer(DizzyArt.drop(), (child, t) {
            if (still) return Opacity(opacity: .9, child: child);
            final f = _fall(t, 2.2);
            return Opacity(
              opacity: f.opacity,
              child: Transform.translate(offset: Offset(0, f.dy * s), child: child),
            );
          }),
        ];
      case DizzyExpression.angry:
        return [
          _layer(DizzyArt.angerMark(), (child, t) {
            final scale = _Motion.lerp(.9, 1.25, _Motion.alternate(t, .8));
            return Transform.scale(scale: still ? 1 : scale, alignment: _at(105, 44), child: child);
          }),
          if (!still)
            for (var i = 0; i < 3; i++)
              _layer(DizzyArt.steam(i), (child, t) {
                final p = _Motion.phase(t, 1.7, i * .55);
                final scale = _Motion.lerp(.5, 1.5, p);
                final dy = _Motion.lerp(8, -30, p);
                final opacity = p < .25
                    ? _Motion.lerp(0, .85, p / .25)
                    : _Motion.lerp(.85, 0, (p - .25) / .75);
                const centers = [(28.0, 46.0), (40.0, 38.0), (22.0, 36.0)];
                return Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(0, dy * s),
                    child: Transform.scale(
                      scale: scale,
                      alignment: _at(centers[i].$1, centers[i].$2),
                      child: child,
                    ),
                  ),
                );
              }),
        ];
      case DizzyExpression.sad:
        return [
          _layer(DizzyArt.tear(), (child, t) {
            if (still) return Opacity(opacity: .9, child: child);
            final f = _fall(t, 2.2);
            return Opacity(
              opacity: f.opacity,
              child: Transform.translate(offset: Offset(0, f.dy * s), child: child),
            );
          }),
        ];
      case DizzyExpression.cheer:
        return [
          for (final second in [false, true])
            _layer(DizzyArt.sparkle(second: second), (child, t) {
              if (still) return child;
              final x = _Motion.alternate(t + (second ? .4 : 0), 1.3);
              return Transform(
                alignment: second ? _at(14, 45) : _at(115, 60),
                transform: Matrix4.identity()
                  ..scaleByDouble(_Motion.lerp(.55, 1.15, x), _Motion.lerp(.55, 1.15, x), 1, 1)
                  ..rotateZ(_Motion.lerp(0, 25, x) * math.pi / 180),
                child: child,
              );
            }),
        ];
      case DizzyExpression.sleep:
        return [_zzz(s, still)];
      case DizzyExpression.calm:
        return const [];
    }
  }

  /// A drop that falls and fades (2.2 s, `ease-in`).
  ({double dy, double opacity}) _fall(double t, double period) {
    final p = _Motion.phase(t, period);
    final eased = p * p;
    final dy = _Motion.lerp(-4, 24, eased);
    final opacity = p < .15
        ? _Motion.lerp(0, .95, p / .15)
        : (p < .8 ? _Motion.lerp(.95, .9, (p - .15) / .65) : _Motion.lerp(.9, 0, (p - .8) / .2));
    return (dy: dy, opacity: opacity);
  }

  /// The two floating "z" letters. SVG text is not drawn by the SVG package, so these are text
  /// widgets placed on the same 130 x 130 grid.
  Widget _zzz(double s, bool still) {
    Widget z(double x, double y, double fontSize, double delay) {
      return ListenableBuilder(
        listenable: time,
        builder: (context, _) {
          final p = still ? .3 : _Motion.phase(time.value, 2.8, delay);
          final opacity = still ? .9 : (p < .3 ? p / .3 : _Motion.lerp(1, 0, (p - .3) / .7));
          final dx = still ? 0.0 : _Motion.lerp(0, 8, p);
          final dy = still ? 0.0 : _Motion.lerp(8, -20, p);
          return Positioned(
            left: (x + dx) * s,
            top: (y + dy - fontSize) * s,
            child: Opacity(
              opacity: opacity.clamp(0, 1),
              child: Text(
                'z',
                style: TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontWeight: FontWeight.w800,
                  fontSize: fontSize * s,
                  height: 1,
                  color: const Color(0xFF9FB2FF),
                ),
              ),
            ),
          );
        },
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [z(98, 62, 18, 0), z(110, 48, 13, 1.2)]),
    );
  }
}
