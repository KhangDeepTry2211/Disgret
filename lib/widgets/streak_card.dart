// 5.3 Gret và biển sống: compact streak card next to the clarity card (spec 003 FR-009,
// FR-013). `highlight` makes the flame pop once, for example after a session that grew the streak.
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'icon_tile.dart';
import 'motion/count_up_text.dart';
import 'sea/clarity_card.dart';
import 'ui/glass.dart';
import 'ui/pressable.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({
    required this.days,
    this.highlight = false,
    this.onTap,
    this.compact = false,
    super.key,
  });

  final int days;
  final bool highlight;

  /// Opens more detail; shows the round chevron (spec 017).
  final VoidCallback? onTap;

  /// Spec 025: a grey field inside the Hôm nay plan card instead of a card of its own.
  final bool compact;

  /// Peach from the pastel habit palette: warm colours are kept for streaks and rewards.
  static const int _paletteIndex = 7;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = AppHabitColors.of(_paletteIndex);
    final off = MediaQuery.disableAnimationsOf(context);

    final flame = IconTile(
      icon: AppIcons.streak,
      colour: colour,
      size: compact ? AppStatCard.icon + AppSpacing.sm : AppStatCard.badge,
    );

    if (compact) {
      return Semantics(
        container: true,
        label: AppStrings.streakSemantics(days),
        excludeSemantics: true,
        child: CompactStatField(
          visual: flame,
          value: CountUpText(
            value: days,
            format: AppStrings.streakDays,
            style: theme.textTheme.titleMedium,
          ),
          label: AppStrings.streakLabel,
          onTap: onTap,
        ),
      );
    }

    // Spec 027 (FocusDone board): a glass card like the other stat cards, the flame in a tinted
    // circle; it pops once when [highlight] is set.
    final round = Container(
      width: AppToday.statIcon,
      height: AppToday.statIcon,
      decoration: BoxDecoration(color: AppTokens.of(context).tint, shape: BoxShape.circle),
      child: Icon(
        AppIcons.streak,
        size: AppButton.iconGlyph - 2,
        color: theme.colorScheme.secondary,
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: AppStrings.streakSemantics(days),
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: GlassCard(
          padding: const EdgeInsets.all(AppSpacing.sm + 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (highlight && !off)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: AppMotion.ringFill,
                  builder: (context, t, child) => Transform.scale(
                    scale: 1 + AppStatCard.popScale * (1 - (2 * t - 1).abs()),
                    child: child,
                  ),
                  child: round,
                )
              else
                round,
              const SizedBox(height: AppSpacing.sm),
              // Like the stat cards beside it (lead's review, 2026-12-06): a big number, a small
              // unit, then the label.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    CountUpText(
                      value: days,
                      format: (days) => '$days',
                      style: theme.textTheme.headlineLarge,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(AppStrings.unitDays, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Text(
                AppStrings.streakTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
