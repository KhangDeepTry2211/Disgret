// 3.5 Diji's way back (spec 032, DijiBack board): praise, then a first goal of five minutes inside
// the running session (lead decision 2: the session clock does not change).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/date_utils.dart';
import '../data/models/event.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/diji_providers.dart';
import '../router/app_router.dart';
import '../services/diji_config.dart';
import '../services/time_format.dart';
import '../theme/app_theme.dart';
import '../widgets/diji/diji_view.dart';
import '../widgets/ui/ui.dart';

class DijiBackScreen extends ConsumerWidget {
  const DijiBackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = dateOnly(ref.watch(clockProvider)());
    // Every counted distraction ended with a return.
    final returns = ref
        .read(eventRepositoryProvider)
        .getAll()
        .where(
          (event) => event.type == EventType.sessionDistracted && dateOnly(event.time) == today,
        )
        .length;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    void back() => context.go(AppRoutes.focus);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) back();
      },
      child: Scaffold(
        body: SkyBackdrop(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: DijiView(state: DijiState.cheer, width: AppDiji.back),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.dijiBackTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      AppStrings.dijiBackBody(returns),
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: MergeSemantics(
                        child: Container(
                          width: AppDiji.ring,
                          height: AppDiji.ring,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.tertiary,
                              width: AppDiji.ringStroke,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                formatClock(DijiConfig.milestone),
                                style: theme.textTheme.displaySmall,
                              ),
                              Text(AppStrings.dijiBackFirst, style: muted),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(AppStrings.dijiBackHint, textAlign: TextAlign.center, style: muted),
                    const SizedBox(height: AppSpacing.md),
                    GradientPillButton(
                      label: AppStrings.dijiBackStart,
                      icon: AppIcons.play,
                      trailingIcon: AppIcons.arrowForward,
                      height: AppButton.compact,
                      onPressed: () {
                        ref.read(dijiControllerProvider).startMilestone();
                        back();
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                    GlassPillButton(label: AppStrings.dijiBackLater, onPressed: back),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
