// 5.4 Góc của Gret (spec 031, Shop and Wardrobe boards): the glass cards, the status pill, the
// grid, the try-on box and the small sea picture.
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_species.dart';
import '../../theme/app_theme.dart';
import '../sea/sea_painter.dart';
import '../ui/ui.dart';
import 'corner_status.dart';

/// "Đang dùng" (gradient), "Đã có" (glass), a price with its pearl, or what still locks it.
class CornerPill extends StatelessWidget {
  const CornerPill(this.status, {super.key});

  final CornerStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final inUse = status.kind == CornerStatusKind.inUse;
    final foreground = switch (status.kind) {
      CornerStatusKind.inUse => AppColors.onNavy,
      CornerStatusKind.locked => theme.colorScheme.onSurfaceVariant,
      CornerStatusKind.owned || CornerStatusKind.price => theme.colorScheme.secondary,
    };

    return Semantics(
      label: status.semantics,
      excludeSemantics: status.semantics != null,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppCorner.pillHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          gradient: inUse ? tokens.buttonGradient : null,
          color: switch (status.kind) {
            CornerStatusKind.inUse => null,
            CornerStatusKind.price => tokens.tint,
            CornerStatusKind.owned || CornerStatusKind.locked => tokens.glass,
          },
          border: inUse || status.kind == CornerStatusKind.price
              ? null
              : Border.all(color: tokens.edge),
          borderRadius: AppRadius.pillBorder,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status.kind == CornerStatusKind.price) ...[
              const PearlIcon(),
              const SizedBox(width: AppSpacing.xs),
            ],
            if (status.kind == CornerStatusKind.locked) ...[
              Icon(AppIcons.lock, size: AppSpacing.md - 2, color: foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                status.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A glass card that opens or chooses one entry. Screen readers hear one button with its name and
/// status.
class CornerTile extends StatelessWidget {
  const CornerTile({
    required this.child,
    required this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
    this.radius = AppRadius.card,
    super.key,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Pressable(
          onTap: onTap,
          child: GlassCard(padding: padding, radius: radius, child: child),
        ),
      ),
    );
  }
}

/// A card with a picture over the name and the status.
class CornerCard extends StatelessWidget {
  const CornerCard({
    required this.preview,
    required this.name,
    required this.status,
    required this.onTap,
    super.key,
  });

  final Widget preview;
  final String name;
  final CornerStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CornerTile(
      onTap: onTap,
      selected: status.kind == CornerStatusKind.inUse,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: AppCorner.pictureAspect,
            child: CornerThumb(
              radius: AppCorner.pictureRadius,
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(padding: const EdgeInsets.all(AppSpacing.xs), child: preview),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          // Pushes the pills of one row onto the same line.
          const Spacer(),
          const SizedBox(height: AppSpacing.xs),
          Align(alignment: Alignment.centerLeft, child: CornerPill(status)),
        ],
      ),
    );
  }
}

/// The pale blue tile behind a drawing.
class CornerThumb extends StatelessWidget {
  const CornerThumb({required this.child, this.radius = AppCorner.thumbRadius, super.key});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? AppCorner.tileDark : AppCorner.tileLight,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(child: child),
    );
  }
}

/// Cards in equal columns; the cards of one row are equally tall and rows grow with large text.
class CornerGrid extends StatelessWidget {
  const CornerGrid({required this.columns, required this.children, super.key});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = AppSpacing.sm + 2;
    return Column(
      children: [
        for (var start = 0; start < children.length; start += columns) ...[
          if (start > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + columns; i++) ...[
                  if (i > start) const SizedBox(width: gap),
                  Expanded(child: i < children.length ? children[i] : const SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The blue-white box a companion is shown in, with an optional chip in its corner.
class CornerPreviewBox extends StatelessWidget {
  const CornerPreviewBox({
    required this.child,
    required this.height,
    this.radius = AppCorner.tryOnRadius,
    this.chip,
    super.key,
  });

  final Widget child;
  final double height;
  final double radius;
  final String? chip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final dark = theme.brightness == Brightness.dark;
    final label = chip;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? AppCorner.previewDark : AppCorner.previewLight,
        ),
        border: Border.all(color: tokens.edge),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Stack(
        children: [
          Center(child: child),
          if (label != null)
            Positioned(
              left: AppSpacing.sm + AppSpacing.xs,
              right: AppSpacing.sm + AppSpacing.xs,
              top: AppSpacing.sm + AppSpacing.xs,
              child: Align(
                alignment: Alignment.topLeft,
                child: GlassSurface(
                  borderRadius: AppRadius.pillBorder,
                  shadow: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + AppSpacing.xs,
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A still picture of a sea, by day or by night.
class SeaPicture extends StatelessWidget {
  const SeaPicture({required this.place, required this.isNight, super.key});

  final SeaPlace place;
  final bool isNight;

  /// The pictures show clear water.
  static const double clarity = 85;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: SeaPainter(
        loop: kAlwaysDismissedAnimation,
        clarity: clarity,
        isNight: isNight,
        place: place,
      ),
    );
  }
}
