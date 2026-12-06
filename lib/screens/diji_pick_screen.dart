// 3.5 Diji's one clip and why it was chosen (spec 032 user story 3, DijiPick board; ADR-0003/0015:
// one clip, no next one).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/motivation_type.dart';
import '../data/models/reel.dart';
import '../l10n/app_strings.dart';
import '../providers/reel_providers.dart';
import '../providers/app_providers.dart';
import '../router/app_router.dart';
import '../services/reel_recommender.dart';
import '../theme/app_theme.dart';
import '../widgets/diji/diji_view.dart';
import '../widgets/ui/ui.dart';

class DijiPickScreen extends ConsumerStatefulWidget {
  const DijiPickScreen({super.key, this.daily = false});

  /// Opened from a start nudge (ADR-0022): no session, and the way back is Hôm nay.
  final bool daily;

  @override
  ConsumerState<DijiPickScreen> createState() => _DijiPickScreenState();
}

class _DijiPickScreenState extends ConsumerState<DijiPickScreen> {
  /// Chosen once per opening, so the screen and the player show the same clip.
  Reel? _reel;

  Reel? _choose(List<Reel> reels) => ReelRecommender(reels)
      .recommend(
        ref.read(profileProvider),
        ReelContext.distracted,
        ref.read(eventRepositoryProvider).getAll(),
        now: ref.read(clockProvider)(),
        limit: 1,
        ignorePins: true,
      )
      .firstOrNull;

  void _back() => context.go(widget.daily ? AppRoutes.today : AppRoutes.focus);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reels = ref.watch(availableReelsProvider);
    final all = reels.value;
    if (all != null) _reel ??= _choose(all);
    final reel = _reel;
    final reasons = ref.watch(profileProvider)?.motivationTypes ?? const <MotivationType>[];
    // The student's first reason that the clip speaks of, if any.
    final reason = reel == null ? null : reasons.where(reel.tags.contains).firstOrNull?.label;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: GlassAppBar(
          title: const Text(AppStrings.dijiPickTitle),
          leading: GlassBackButton(onPressed: _back),
        ),
        body: SkyBackdrop(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (reel == null)
                  GlassCard(
                    child: reels.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : const Text(AppStrings.dijiPickNone),
                  )
                else ...[
                  _ClipCard(reel: reel, reason: reason),
                  const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.dijiPickWhy,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        _Why(
                          reason == null
                              ? AppStrings.dijiPickGeneral
                              : AppStrings.dijiPickBecause(reason),
                        ),
                        _Why(AppStrings.dijiPickLength(reel.lengthSec)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  GradientPillButton(
                    label: AppStrings.dijiPickWatch(reel.lengthSec),
                    icon: AppIcons.play,
                    trailingIcon: AppIcons.arrowForward,
                    height: AppButton.compact,
                    onPressed: () => context.go(
                      widget.daily ? AppRoutes.dijiDailyClip(reel.id) : AppRoutes.dijiClip(reel.id),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                  Text(
                    AppStrings.dijiPickOnlyOne,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The clip's card: Diji, the reason and the title (the app has no still pictures of reels).
class _ClipCard extends StatelessWidget {
  const _ClipCard({required this.reel, required this.reason});

  final Reel reel;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final because = reason;

    return Container(
      constraints: const BoxConstraints(minHeight: AppDiji.pickHeight),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: AppTokens.of(context).buttonGradient,
        borderRadius: BorderRadius.circular(AppDiji.pickRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (because != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              decoration: const BoxDecoration(
                color: AppColors.navyGlass,
                borderRadius: AppRadius.pillBorder,
              ),
              child: Text(
                AppStrings.dijiPickReason(because),
                style: theme.textTheme.labelLarge?.copyWith(color: AppColors.onNavy),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          const Center(
            child: DijiView(state: DijiState.calm, width: AppDiji.back),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(reel.title, style: theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy)),
        ],
      ),
    );
  }
}

class _Why extends StatelessWidget {
  const _Why(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.done, size: AppSpacing.md + 2, color: theme.colorScheme.secondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
