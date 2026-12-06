// 4.2 Màn Thành tích (ảnh 19 chỉ tham khảo bố cục lưới): 9 cấp theo TỔNG số lần hoàn thành
// của mọi thói quen (10, 30, 66, 100, 200, 365, 500, 750, 1000 lần, xem achievements.dart).
// Spec 027 (Achievements board): hexagon badges, gradient with a star when reached, grey with a
// lock when not. Still parked (ADR-0004): no route leads here.
// Tách riêng với 4 huy hiệu Hành trình 66 ngày trong màn chi tiết từng thói quen.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/achievements.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import '../data/mascot_mood.dart';
import '../widgets/mascot/gret_svg.dart';
import '../widgets/ui/ui.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final total = ref.watch(completionTotalProvider);
    final level = Achievements.levelFor(total);
    final next = Achievements.nextTarget(total);

    // Spec 027 (Achievements board, D4: still parked, no route): a glass summary card with the
    // round Gret, then the nine levels as hexagon badges.
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(title: Text('Thành tích')),
      body: SkyBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tổng số lần hoàn thành', style: theme.textTheme.labelLarge),
                          Text('$total', style: theme.textTheme.displaySmall),
                          Text(
                            level == 0 ? 'Chưa có cấp nào' : 'Cấp $level',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          GradientProgressBar(value: Achievements.progressToNext(total), height: 6),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            next == null
                                ? 'Bạn đã đạt cấp cao nhất!'
                                : 'Còn ${next - total} lần nữa tới Cấp ${level + 1}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const GretSvg(mood: MascotMood.happy, width: AppAchievements.gret),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Wrap chứ không dùng GridView: ô tự cao theo chữ, không bị tràn khi chữ
              // xuống 2 dòng trên màn hình hẹp hoặc khi người dùng phóng to cỡ chữ.
              LayoutBuilder(
                builder: (context, constraints) {
                  final cellWidth = (constraints.maxWidth - 2 * AppSpacing.sm) / 3;
                  return Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.md,
                    children: [
                      for (var i = 0; i < Achievements.levels.length; i++)
                        SizedBox(
                          width: cellWidth,
                          child: _LevelCell(
                            level: i + 1,
                            target: Achievements.levels[i],
                            total: total,
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Mỗi thói quen mỗi ngày làm xong được tính 1 lần, cộng dồn mọi thói quen. '
                'Khác với 4 huy hiệu "Hành trình 66 ngày" trong màn chi tiết của từng thói quen.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCell extends StatelessWidget {
  const _LevelCell({required this.level, required this.target, required this.total});

  final int level;
  final int target;
  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unlocked = total >= target;

    return Semantics(
      container: true,
      label: 'Cấp $level, $target lần, ${unlocked ? 'đã đạt' : 'chưa đạt'}',
      excludeSemantics: true,
      child: Column(
        children: [
          _Hexagon(unlocked: unlocked, target: target),
          const SizedBox(height: AppSpacing.xs),
          Text(unlocked ? 'Đã đạt' : 'Chưa đạt', style: theme.textTheme.labelMedium),
          Text(
            unlocked ? 'Cấp $level' : 'Còn ${target - total} lần',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The board's hexagon badge: the primary gradient with a star when reached, a soft grey with a
/// lock when not; the target in the middle.
class _Hexagon extends StatelessWidget {
  const _Hexagon({required this.unlocked, required this.target});

  final bool unlocked;
  final int target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    final foreground = unlocked ? AppColors.onNavy : AppColors.white.withValues(alpha: 0.9);
    return ClipPath(
      clipper: const _HexagonClipper(),
      child: Container(
        width: AppAchievements.hexWidth,
        height: AppAchievements.hexHeight,
        decoration: BoxDecoration(
          gradient: unlocked ? tokens.buttonGradient : null,
          color: unlocked ? null : AppAchievements.locked,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              unlocked ? AppIcons.starFilled : AppIcons.lock,
              size: AppSpacing.md + 2,
              color: foreground,
            ),
            Text('$target', style: theme.textTheme.titleLarge?.copyWith(color: foreground)),
          ],
        ),
      ),
    );
  }
}

class _HexagonClipper extends CustomClipper<Path> {
  const _HexagonClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h * 0.75)
      ..lineTo(w / 2, h)
      ..lineTo(0, h * 0.75)
      ..lineTo(0, h * 0.25)
      ..close();
  }

  @override
  bool shouldReclip(_HexagonClipper oldClipper) => false;
}
