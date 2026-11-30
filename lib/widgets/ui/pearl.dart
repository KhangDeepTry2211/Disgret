// 5.4 Ngọc trai (spec 031): the small white pearl of the redesign and the glass chip that shows the
// balance in a top bar.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import 'glass.dart';

class PearlIcon extends StatelessWidget {
  const PearlIcon({this.size = AppPearl.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: Alignment(-0.35, -0.35),
            colors: [AppPearl.face, AppPearl.shade],
          ),
          border: Border.fromBorderSide(
            BorderSide(color: AppPearl.edge, width: AppPearl.edgeWidth),
          ),
        ),
      ),
    );
  }
}

/// The balance in a glass pill; screen readers hear "N ngọc trai".
class PearlChip extends StatelessWidget {
  const PearlChip({required this.pearls, super.key});

  final int pearls;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      label: AppStrings.cornerPearls(pearls),
      excludeSemantics: true,
      child: GlassSurface(
        borderRadius: AppRadius.pillBorder,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppButton.icon),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PearlIcon(size: AppPearl.chipSize),
                const SizedBox(width: AppSpacing.sm),
                Text('$pearls', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
