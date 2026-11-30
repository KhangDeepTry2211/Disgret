// 3.5 Diji's question on return (spec 032, DijiSheet board). Late at night it advises sleep and
// offers no clip.
import 'package:material_ui/material_ui.dart';

import '../../data/models/diji_settings.dart';
import '../../l10n/app_strings.dart';
import '../../services/diji_config.dart';
import '../../services/time_format.dart';
import '../../theme/app_theme.dart';
import '../ui/ui.dart';
import 'diji_view.dart';

enum DijiChoice { study, clip, rest, sleep, muteToday }

/// Null when the sheet is closed, which means: keep studying.
Future<DijiChoice?> showDijiSheet(
  BuildContext context, {
  required Duration away,
  required DijiSettings settings,
  required bool lateNight,
}) => showAppBottomSheet<DijiChoice>(
  context,
  builder: (_) => DijiSheet(away: away, settings: settings, lateNight: lateNight),
);

class DijiSheet extends StatelessWidget {
  const DijiSheet({required this.away, required this.settings, required this.lateNight, super.key});

  /// Time away, in session time.
  final Duration away;
  final DijiSettings settings;
  final bool lateNight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final direct = settings.tone == DijiTone.direct;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    void choose(DijiChoice? choice) => Navigator.of(context).pop(choice);
    const gap = SizedBox(height: AppSpacing.sm + 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            DijiView(state: lateNight ? DijiState.sleep : DijiState.alert, width: AppDiji.sheet),
            const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lateNight
                        ? AppStrings.dijiSleepTitle
                        : AppStrings.dijiSheetTitle(formatSpoken(away)),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    lateNight ? AppStrings.dijiSleepBody(direct) : AppStrings.dijiSheetBody(direct),
                    style: muted,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (lateNight) ...[
          _Option(
            icon: AppIcons.quietHours,
            title: AppStrings.dijiSleepSheetStudy,
            hint: AppStrings.dijiSleepSheetStudyHint,
            primary: true,
            onTap: () => choose(DijiChoice.sleep),
          ),
          gap,
          TextButton(
            onPressed: () => choose(null),
            child: const Text(AppStrings.dijiSleepSheetKeep),
          ),
        ] else ...[
          _Option(
            icon: AppIcons.play,
            title: AppStrings.dijiSheetStudy,
            hint: AppStrings.dijiSheetStudyHint,
            primary: true,
            onTap: () => choose(DijiChoice.study),
          ),
          if (settings.suggestClip) ...[
            gap,
            _Option(
              icon: AppIcons.clip,
              title: AppStrings.dijiSheetClip,
              hint: AppStrings.dijiSheetClipHint,
              onTap: () => choose(DijiChoice.clip),
            ),
          ],
          gap,
          _Option(
            icon: AppIcons.restBreak,
            title: AppStrings.dijiSheetBreak,
            hint: AppStrings.dijiSheetBreakHint(DijiConfig.breakMinutes),
            onTap: () => choose(DijiChoice.rest),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: () => choose(DijiChoice.muteToday),
          child: const Text(AppStrings.dijiMuteToday),
        ),
      ],
    );
  }
}

/// One choice: an icon tile, what it does and a short line; the primary one is the gradient.
class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final foreground = primary ? AppColors.onNavy : theme.colorScheme.onSurface;
    final secondary = primary ? AppColors.onNavy : theme.colorScheme.onSurfaceVariant;
    const radius = BorderRadius.all(Radius.circular(AppDiji.optionRadius));

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.sm + AppSpacing.xs,
      ),
      child: Row(
        children: [
          Container(
            width: AppSettings.iconTile,
            height: AppSettings.iconTile,
            decoration: BoxDecoration(
              color: primary ? AppColors.navyGlass : tokens.tint,
              borderRadius: AppRadius.inputBorder,
            ),
            child: Icon(icon, color: primary ? AppColors.onNavy : theme.colorScheme.secondary),
          ),
          const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(color: foreground)),
                Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: secondary)),
              ],
            ),
          ),
        ],
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Pressable(
          onTap: onTap,
          child: primary
              ? DecoratedBox(
                  decoration: BoxDecoration(gradient: tokens.buttonGradient, borderRadius: radius),
                  child: content,
                )
              : GlassSurface(borderRadius: radius, child: content),
        ),
      ),
    );
  }
}
