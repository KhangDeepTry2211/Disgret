// 5.2 Pill segments (spec 027; FocusSetup, Habits, CreateHabit and Settings boards): a glass
// track with equal segments; the chosen one is the primary gradient pill with white text. Screen
// readers hear each option as a button with its selected state.
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'glass.dart';

class PillSegments<T> extends StatelessWidget {
  const PillSegments({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// Each option's value and label, left to right.
  final List<(T, String)> options;

  /// The chosen value; null when none is chosen (for example a custom value).
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final duration = AppMotion.of(context, AppMotion.press);

    return GlassSurface(
      borderRadius: AppRadius.pillBorder,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          children: [
            for (final (value, label) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(value),
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppEasing.out,
                      height: AppButton.segment,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                      decoration: BoxDecoration(
                        gradient: value == selected ? tokens.buttonGradient : null,
                        borderRadius: AppRadius.pillBorder,
                        boxShadow: value == selected
                            ? [
                                BoxShadow(
                                  color: tokens.glow,
                                  blurRadius: AppButton.glowBlurPressed,
                                  offset: const Offset(0, AppButton.glowOffsetPressed),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: value == selected
                              ? AppColors.onNavy
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
