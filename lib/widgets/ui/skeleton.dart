// 5.2 Loading placeholders (spec 026, Skeleton board): soft rounded bones with a slow light sweep.
// The sweep is constant motion, so it is linear; it stops when animations are removed.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'glass.dart';

/// Sweeps a soft band of light across every [SkeletonBox] below it every [AppMotion.shimmer].
class Skeleton extends StatefulWidget {
  const Skeleton({required this.child, super.key});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _sweep
        ..stop()
        ..value = 0;
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Screen readers hear one "Đang tải" instead of empty boxes.
    return Semantics(
      label: AppStrings.loading,
      container: true,
      child: ExcludeSemantics(
        child: still
            ? widget.child
            : AnimatedBuilder(
                animation: _sweep,
                child: widget.child,
                builder: (context, child) => ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (bounds) {
                    final x = -1 + 3 * _sweep.value;
                    return LinearGradient(
                      begin: Alignment(x - 1, 0),
                      end: Alignment(x, 0),
                      colors: [tokens.bone, AppColors.boneShine, tokens.bone],
                    ).createShader(bounds);
                  },
                  child: child,
                ),
              ),
      ),
    );
  }
}

/// One bone: a rounded block in the bone colour.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    this.width,
    this.height = AppSpacing.md,
    this.radius = AppRadius.pill,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTokens.of(context).bone,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Loading placeholder for a column of cards (Tiến độ → Phiên học): [cards] glass cards, each with
/// a title bone, a big number bone and two text bones.
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({this.cards = 3, this.padding = EdgeInsets.zero, super.key});

  final int cards;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < cards; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            const GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 116, height: 18),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(width: 80, height: 34, radius: AppRadius.small),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 12),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 180, height: 12),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading placeholder for a list of rows (Ứng dụng bị chặn): an icon bone, a name bone and a
/// switch bone per row.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({this.rows = 6, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < rows; i++)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  SkeletonBox(width: AppButton.icon, height: AppButton.icon),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: SkeletonBox(height: 16)),
                  SizedBox(width: AppSpacing.xl),
                  SkeletonBox(width: 50, height: 30),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
