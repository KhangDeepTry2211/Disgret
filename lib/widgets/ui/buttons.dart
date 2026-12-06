// 5.2 Secondary buttons (spec 026): the glass pill and the 44 px round icon button. The primary
// gradient button is GradientPillButton.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'glass.dart';
import 'pressable.dart';

/// A glass pill for secondary actions ("Tạm dừng", "Kết thúc").
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = AppButton.glass,
    super.key,
  });

  final String label;

  /// Null shows the button disabled.
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onPressed != null;
    final foreground = enabled
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withValues(alpha: AppButton.disabledText);
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: Pressable(
        onTap: enabled
            ? () {
                if (!kIsWeb) HapticFeedback.selectionClick();
                onPressed!();
              }
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: GlassSurface(
            borderRadius: AppRadius.pillBorder,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg - AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: foreground, size: AppButton.iconGlyph),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Faces of [RoundIconButton]: glass on the page, the primary gradient, or translucent white on
/// the night sky.
enum RoundIconVariant { glass, primary, onDark }

/// A round icon button, at least 44 × 44. Screen readers read [tooltip], then [semanticsValue]
/// (say, a count shown on a badge beside the button).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.variant = RoundIconVariant.glass,
    this.size = AppButton.icon,
    this.semanticsValue,
    super.key,
  }) : assert(size >= AppButton.icon, 'Touch targets are at least 44');

  final IconData icon;
  final String tooltip;
  final String? semanticsValue;
  final VoidCallback? onPressed;
  final RoundIconVariant variant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final round = BorderRadius.circular(size / 2);
    final enabled = onPressed != null;

    final Color iconColor = switch (variant) {
      RoundIconVariant.glass => scheme.onSurface,
      RoundIconVariant.primary || RoundIconVariant.onDark => AppColors.onNavy,
    };
    final glyph = SizedBox.square(
      dimension: size,
      child: Icon(
        icon,
        size: AppButton.iconGlyph,
        color: enabled ? iconColor : iconColor.withValues(alpha: AppButton.disabledText),
      ),
    );

    final Widget face = switch (variant) {
      RoundIconVariant.glass => GlassSurface(borderRadius: round, child: glyph),
      RoundIconVariant.onDark => GlassSurface(
        borderRadius: round,
        color: AppColors.navyGlass,
        solid: AppColors.navy,
        edge: AppColors.navyGlassBorder,
        shadow: false,
        child: glyph,
      ),
      RoundIconVariant.primary => DecoratedBox(
        decoration: BoxDecoration(
          gradient: tokens.buttonGradient,
          borderRadius: round,
          boxShadow: [
            BoxShadow(
              color: tokens.glow,
              blurRadius: AppButton.glowBlurPressed,
              offset: const Offset(0, AppButton.glowOffsetPressed + 1),
            ),
          ],
        ),
        child: glyph,
      ),
    };

    // Like Material's IconButton, the tooltip is what screen readers read (and what tests find).
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      value: semanticsValue,
      child: Tooltip(
        message: tooltip,
        child: Pressable(
          onTap: enabled
              ? () {
                  if (!kIsWeb) HapticFeedback.selectionClick();
                  onPressed!();
                }
              : null,
          child: face,
        ),
      ),
    );
  }
}
