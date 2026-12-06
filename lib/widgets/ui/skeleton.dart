// 5.2 Loading placeholders (spec 026, Skeleton board): soft rounded bones with a slow light sweep.
// The sweep is constant motion, so it is linear; it stops when animations are removed.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';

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
