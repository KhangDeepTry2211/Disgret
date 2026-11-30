// 4.2 Màn Thành tích: 9 cấp theo TỔNG số lần hoàn thành của mọi thói quen (10, 30, 66, 100, 200,
// 365, 500, 750, 1000 lần, xem achievements.dart). Spec 031 (Achievements2 board): a blue summary
// card and one row per level with a progress ring. Still parked (ADR-0004): no route leads here.
// Tách riêng với 4 huy hiệu Hành trình 66 ngày trong màn chi tiết từng thói quen.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/achievements.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/gret_corner_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final total = ref.watch(completionTotalProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(
        title: const Text(AppStrings.achievementsTitle),
        actions: [PearlChip(pearls: ref.watch(pearlBalanceProvider))],
      ),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: GlassScope(
            blur: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _Summary(total: total),
                for (var i = 0; i < Achievements.levels.length; i++) ...[
                  const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                  _LevelRow(level: i + 1, target: Achievements.levels[i], total: total),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(AppStrings.achievementsHint, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The blue card: levels reached out of nine, the total and what the next level needs.
class _Summary extends StatelessWidget {
  const _Summary({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final level = Achievements.levelFor(total);
    final next = Achievements.nextTarget(total);
    final count = Achievements.levels.length;
    final secondary = theme.textTheme.bodySmall?.copyWith(color: AppColors.onNavy);

    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: tokens.buttonGradient,
          borderRadius: BorderRadius.circular(AppAchievements.summaryRadius),
          boxShadow: tokens.softShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: AppAchievements.trophyBox,
                height: AppAchievements.trophyBox,
                decoration: BoxDecoration(
                  color: AppColors.navyGlass,
                  borderRadius: BorderRadius.circular(AppAchievements.trophyRadius),
                ),
                child: const Icon(AppIcons.trophy, color: AppColors.onNavy),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.achievementsLevels(level, count),
                      style: theme.textTheme.titleLarge?.copyWith(color: AppColors.onNavy),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: AppRadius.pillBorder,
                      child: LinearProgressIndicator(
                        value: level / count,
                        minHeight: AppAchievements.bar,
                        color: AppAchievements.barFill,
                        backgroundColor: AppAchievements.barTrack,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(AppStrings.achievementsTotal(total), style: secondary),
                    Text(
                      next == null
                          ? AppStrings.achievementsTop
                          : AppStrings.achievementsNext(next - total, level + 1),
                      style: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One level: the ring towards its target, what it needs, the count and whether it is reached.
class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.level, required this.target, required this.total});

  final int level;
  final int target;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reached = total >= target;
    final accent = theme.colorScheme.secondary;
    final muted = theme.colorScheme.onSurfaceVariant;

    return MergeSemantics(
      key: ValueKey('achievement-level-$level'),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xs,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: AppAchievements.ring,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: Achievements.progressOf(total, target),
                      strokeWidth: AppAchievements.ringStroke,
                      strokeCap: StrokeCap.round,
                      color: accent,
                      backgroundColor: theme.colorScheme.outlineVariant,
                    ),
                    Icon(
                      reached ? AppIcons.starFilled : AppIcons.lock,
                      color: reached ? accent : muted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.achievementsLevel(level), style: theme.textTheme.titleMedium),
                  Text(
                    AppStrings.achievementsNeed(target),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  Text(
                    AppStrings.achievementsCount(math.min(total, target), target),
                    style: theme.textTheme.labelMedium?.copyWith(color: accent),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              reached ? AppStrings.achievementsReached : AppStrings.achievementsNotReached,
              style: theme.textTheme.labelLarge?.copyWith(color: reached ? accent : muted),
            ),
          ],
        ),
      ),
    );
  }
}
