// 5.3 Gret và biển sống: ring card with the sea clarity and its label (spec 003 FR-009).
import 'package:material_ui/material_ui.dart';

import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';
import '../../theme/app_theme.dart';
import '../icon_tile.dart';
import '../motion/count_up_text.dart';

class ClarityCard extends StatelessWidget {
  const ClarityCard({required this.clarity, this.onTap, this.compact = false, super.key});

  /// 0–100.
  final double clarity;

  /// Opens more detail; shows the round chevron (spec 017).
  final VoidCallback? onTap;

  /// Spec 025: a grey field inside the Hôm nay plan card (small ring, value, label) instead of a
  /// card of its own.
  final bool compact;

  static String labelFor(double clarity) => switch (ClarityLevel.of(clarity)) {
    ClarityLevel.clear => AppStrings.clarityClear,
    ClarityLevel.hazy => AppStrings.clarityHazy,
    ClarityLevel.murky => AppStrings.clarityMurky,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final off = MediaQuery.disableAnimationsOf(context);
    final percent = clarity.round();

    final ring = TweenAnimationBuilder<double>(
      tween: Tween(begin: off ? clarity / 100 : 0, end: clarity / 100),
      duration: off ? Duration.zero : AppMotion.ringFill,
      curve: AppMotion.curve,
      builder: (context, value, _) => CircularProgressIndicator(
        value: value,
        strokeWidth: compact ? AppStatCard.ringStroke - 1 : AppStatCard.ringStroke,
        strokeCap: StrokeCap.round,
        color: theme.colorScheme.tertiary,
        backgroundColor: AppColors.heatOf(context).first,
      ),
    );

    if (compact) {
      return CompactStatField(
        visual: ring,
        value: CountUpText(
          value: percent,
          format: AppStrings.clarityPercent,
          style: theme.textTheme.titleMedium,
        ),
        label: labelFor(clarity),
        onTap: onTap,
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppStatCard.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(dimension: AppStatCard.badge, child: ring),
                  const Spacer(),
                  if (onTap != null) const ChevronCircle(),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              CountUpText(
                value: percent,
                format: AppStrings.clarityPercent,
                style: theme.textTheme.titleLarge,
              ),
              Text(
                labelFor(clarity),
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spec 025: a grey rounded field with a small visual, a value and a label, like the paired fields
/// of the reference's search form. Used by [ClarityCard] and the streak card in compact mode.
class CompactStatField extends StatelessWidget {
  const CompactStatField({
    required this.visual,
    required this.value,
    required this.label,
    this.onTap,
    super.key,
  });

  final Widget visual;
  final Widget value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppToday.fieldBorder,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppToday.fieldPadding),
          child: Row(
            children: [
              SizedBox.square(dimension: AppStatCard.icon + AppSpacing.sm, child: visual),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    value,
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  AppIcons.next,
                  size: AppSpacing.md + 2,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
