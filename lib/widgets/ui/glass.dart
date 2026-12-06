// 5.2 Glass surfaces (spec 026): frosted glass over a soft blue backdrop, with a solid fallback on
// the web and for weak emulators (AppGlass, research R3).
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Decides whether glass below it blurs what is behind it. Without a scope the default is
/// [AppGlass.blurByDefault] (off on the web and with `DISGRET_SOLID_GLASS`).
class GlassScope extends InheritedWidget {
  const GlassScope({required this.blur, required super.child, super.key});

  final bool blur;

  static bool blurOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassScope>()?.blur ?? AppGlass.blurByDefault;

  @override
  bool updateShouldNotify(GlassScope oldWidget) => blur != oldWidget.blur;
}

/// The glass layer under every glass piece: a translucent fill, a thin bright edge and a soft
/// shadow. With blur off it paints [solid] (or the fill over the page) instead.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    required this.borderRadius,
    this.color,
    this.solid,
    this.edge,
    this.shadow = true,
    super.key,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// Translucent fill; defaults to the glass token.
  final Color? color;

  /// Opaque fallback; defaults to the glass token's solid colour, or [color] over the page.
  final Color? solid;

  /// Edge colour; defaults to the edge token.
  final Color? edge;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final blur = GlassScope.blurOf(context);
    final fill = color ?? tokens.glass;
    final fallback =
        solid ??
        (color == null
            ? tokens.glassSolid
            : Color.alphaBlend(fill, Theme.of(context).colorScheme.surface));
    final face = DecoratedBox(
      decoration: BoxDecoration(
        color: blur ? fill : fallback,
        borderRadius: borderRadius,
        border: Border.all(color: edge ?? tokens.edge),
      ),
      // List tiles and ink on glass paint on this clear Material, not hidden under the fill.
      child: Material(type: MaterialType.transparency, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow ? tokens.softShadow : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: AppGlass.sigma, sigmaY: AppGlass.sigma),
                child: face,
              )
            : face,
      ),
    );
  }
}

/// A glass card (24 corners). [onBlue] gives the blue "Tiến độ hôm nay" card with white text.
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadius.card,
    this.onBlue = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool onBlue;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    Widget content = Padding(padding: padding, child: child);
    if (onBlue) {
      content = IconTheme.merge(
        data: const IconThemeData(color: AppColors.onNavy),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.onNavy),
          child: content,
        ),
      );
    }
    return GlassSurface(
      borderRadius: BorderRadius.circular(radius),
      color: onBlue ? tokens.blueCard : null,
      edge: onBlue ? tokens.blueCardEdge : null,
      child: content,
    );
  }
}

/// The page background with four soft blobs behind glass (tokens blobs, drawn as radial
/// gradients, so no blur filter is needed). Positions scale with the screen width.
class SkyBackdrop extends StatelessWidget {
  const SkyBackdrop({required this.child, super.key});

  /// Width of the design boards the blob positions were measured on.
  static const double boardWidth = 390;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.hasBoundedWidth ? constraints.maxWidth / boardWidth : 1.0;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              for (final blob in tokens.blobs)
                Positioned(
                  left: blob.dx * scale,
                  top: blob.dy * scale,
                  width: blob.size * scale,
                  height: blob.size * scale,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            blob.color.withValues(alpha: blob.opacity),
                            blob.color.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              child,
            ],
          );
        },
      ),
    );
  }
}
