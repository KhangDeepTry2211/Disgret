// 5.2 Design system gallery goldens (spec 026, research R5). Text rasterising differs between
// Windows and the Linux CI, so the images are compared on Windows only; CI runs
// test/design_system_test.dart, which checks the same pieces by their properties.
// Regenerate after an intended visual change: flutter test test/goldens --update-goldens
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

class _Gallery extends StatelessWidget {
  const _Gallery();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SkyBackdrop(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Quay lại',
                          onPressed: () {},
                        ),
                        const Spacer(),
                        Text('Thói quen', style: text.headlineSmall),
                        const Spacer(),
                        RoundIconButton(
                          icon: Icons.add,
                          tooltip: 'Thêm',
                          variant: RoundIconVariant.primary,
                          onPressed: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Đọc giáo trình CSC10003', style: text.titleMedium),
                          Text('25 phút · Sáng', style: text.bodySmall),
                          const SizedBox(height: AppSpacing.sm),
                          const GradientProgressBar(value: 0.6),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GlassCard(
                      onBlue: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tiến độ hôm nay',
                            style: text.titleLarge?.copyWith(color: AppColors.onNavy),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          GradientPillButton(
                            label: 'Bắt đầu 5 phút',
                            icon: Icons.play_arrow_rounded,
                            height: 50,
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: GlassPillButton(
                            label: 'Tạm dừng',
                            icon: Icons.pause,
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: GlassPillButton(
                            label: 'Kết thúc',
                            icon: Icons.close,
                            onPressed: () {},
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Skeleton(
                      child: Row(
                        children: [
                          SkeletonBox(width: 44, height: 44),
                          SizedBox(width: AppSpacing.md),
                          Expanded(child: SkeletonBox(height: 20)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FloatingNavBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                destinations: const [
                  NavigationDestination(icon: Icon(AppIcons.home), label: AppStrings.tabToday),
                  NavigationDestination(icon: Icon(AppIcons.habits), label: AppStrings.tabHabits),
                  NavigationDestination(icon: Icon(AppIcons.stats), label: AppStrings.tabProgress),
                ],
              ),
              const SizedBox(height: AppShell.bottomInset),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  // Real Material icons instead of the test font's boxes (the Flutter SDK ships the font).
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    for (final blur in [true, false]) {
      final variant = blur ? 'glass' : 'solid';
      testWidgets('design system gallery, $name, $variant', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            // Still frame: the shimmer and press feedback do not move.
            builder: (context, app) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: GlassScope(blur: blur, child: app!),
            ),
            home: const _Gallery(),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(_Gallery),
          matchesGoldenFile('design_system_${name}_$variant.png'),
        );
      }, skip: !Platform.isWindows);
    }
  }
}
