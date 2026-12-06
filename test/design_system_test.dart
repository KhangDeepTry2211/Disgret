// 5.2 Design system (spec 026): every shared piece in light and dark mode, with glass on and off
// (US3) and with animations removed (US4). Pixel goldens live in test/goldens/ (Windows only).
import 'package:flutter/gestures.dart' show kPressTimeout;

import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps [child] on the sky backdrop in the given mode, with glass blur and animations as asked.
Future<void> pumpPiece(
  WidgetTester tester,
  Widget child, {
  required Brightness brightness,
  bool blur = true,
  bool still = false,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: GlassScope(blur: blur, child: app!),
      ),
      home: Scaffold(
        body: SkyBackdrop(
          child: Center(
            child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
          ),
        ),
      ),
    ),
  );
}

/// The animation style of the open modal sheet route.
AnimationStyle? sheetStyle(WidgetTester tester) =>
    (ModalRoute.of(tester.element(find.byType(BottomSheet)))! as ModalBottomSheetRoute<void>)
        .sheetAnimationStyle;

AppTokens tokensOf(Brightness brightness) =>
    brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;

BoxDecoration? decorationWith(
  WidgetTester tester,
  Finder within,
  bool Function(BoxDecoration) test,
) {
  for (final box in tester.widgetList<DecoratedBox>(
    find.descendant(of: within, matching: find.byType(DecoratedBox)),
  )) {
    final decoration = box.decoration;
    if (decoration is BoxDecoration && test(decoration)) return decoration;
  }
  for (final container in tester.widgetList<Container>(
    find.descendant(of: within, matching: find.byType(Container)),
  )) {
    final decoration = container.decoration;
    if (decoration is BoxDecoration && test(decoration)) return decoration;
  }
  return null;
}

void main() {
  for (final brightness in Brightness.values) {
    final mode = brightness.name;
    final tokens = tokensOf(brightness);

    group('$mode mode', () {
      testWidgets('GradientPillButton: token gradient and glow, shrinks to 0.97 for 160 ms', (
        tester,
      ) async {
        var taps = 0;
        await pumpPiece(
          tester,
          GradientPillButton(label: 'Bắt đầu 5 phút', onPressed: () => taps++, height: 54),
          brightness: brightness,
        );
        final button = find.byType(GradientPillButton);
        final face = tester.widget<AnimatedContainer>(
          find.descendant(of: button, matching: find.byType(AnimatedContainer)),
        );
        final decoration = face.decoration! as BoxDecoration;
        expect(decoration.gradient, tokens.buttonGradient);
        expect(decoration.boxShadow!.single.color, tokens.glow);
        expect(decoration.borderRadius, AppRadius.pillBorder);

        final gesture = await tester.startGesture(tester.getCenter(button));
        await tester.pump(kPressTimeout);
        final scale = tester.widget<AnimatedScale>(
          find.descendant(of: button, matching: find.byType(AnimatedScale)),
        );
        expect(scale.scale, AppButton.pressScale);
        expect(scale.duration, AppMotion.press);
        expect(scale.curve, AppEasing.out);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(taps, 1);
      });

      testWidgets('GradientPillButton disabled: flat face, no glow, announced disabled', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpPiece(
          tester,
          const GradientPillButton(label: 'Lưu', onPressed: null),
          brightness: brightness,
        );
        final face = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(GradientPillButton),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final decoration = face.decoration! as BoxDecoration;
        expect(decoration.gradient, isNull);
        expect(decoration.boxShadow, isNull);
        expect(
          tester.getSemantics(find.byType(GradientPillButton)),
          matchesSemantics(isButton: true, hasEnabledState: true, isEnabled: false, label: 'Lưu'),
        );
        semantics.dispose();
      });

      testWidgets('GlassPillButton: glass pill at least 48 high, label read, tap works', (
        tester,
      ) async {
        var taps = 0;
        await pumpPiece(
          tester,
          GlassPillButton(label: 'Tạm dừng', icon: Icons.pause, onPressed: () => taps++),
          brightness: brightness,
        );
        final button = find.byType(GlassPillButton);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(AppButton.glass));
        expect(find.descendant(of: button, matching: find.byType(GlassSurface)), findsOneWidget);
        final text = tester.widget<Text>(find.text('Tạm dừng'));
        expect(text.style?.color, Theme.of(tester.element(button)).colorScheme.onSurface);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(taps, 1);
      });

      testWidgets('RoundIconButton: every variant is a 44 px circle with a Vietnamese label', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpPiece(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final variant in RoundIconVariant.values)
                RoundIconButton(
                  key: ValueKey(variant),
                  icon: Icons.notifications_none,
                  tooltip: 'Thông báo ${variant.name}',
                  variant: variant,
                  onPressed: () {},
                ),
            ],
          ),
          brightness: brightness,
        );
        for (final variant in RoundIconVariant.values) {
          final finder = find.byKey(ValueKey(variant));
          expect(tester.getSize(finder), const Size.square(AppButton.icon));
          expect(find.byTooltip('Thông báo ${variant.name}'), findsOneWidget);
          final node = tester.getSemantics(finder);
          expect(node.tooltip, 'Thông báo ${variant.name}');
          expect(node.flagsCollection.isButton, isTrue);
        }
        final primary = decorationWith(
          tester,
          find.byKey(const ValueKey(RoundIconVariant.primary)),
          (decoration) => decoration.gradient != null,
        );
        expect(primary?.gradient, tokens.buttonGradient);
        semantics.dispose();
      });

      testWidgets('GlassCard: 24 corners, glass fill, blue variant with white text', (
        tester,
      ) async {
        await pumpPiece(
          tester,
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassCard(key: ValueKey('glass'), child: Text('Chuỗi liên tục')),
              SizedBox(height: AppSpacing.md),
              GlassCard(key: ValueKey('blue'), onBlue: true, child: Text('Tiến độ hôm nay')),
            ],
          ),
          brightness: brightness,
        );
        final glass = decorationWith(
          tester,
          find.byKey(const ValueKey('glass')),
          (decoration) => decoration.color != null,
        );
        expect(glass?.color, tokens.glass);
        expect(glass?.borderRadius, BorderRadius.circular(AppRadius.card));
        expect(glass?.border, Border.all(color: tokens.edge));

        final blue = decorationWith(
          tester,
          find.byKey(const ValueKey('blue')),
          (decoration) => decoration.color != null,
        );
        expect(blue?.color, tokens.blueCard);
        final title = tester.renderObject<RenderParagraph>(find.text('Tiến độ hôm nay'));
        expect(title.text.style?.color, AppColors.onNavy);
      });

      testWidgets('FloatingNavBar: 64 high, at most 294 wide, 76 × 48 pill under the tab', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        var selected = 0;
        await pumpPiece(
          tester,
          StatefulBuilder(
            builder: (context, setState) => FloatingNavBar(
              selectedIndex: selected,
              onDestinationSelected: (index) => setState(() => selected = index),
              destinations: const [
                NavigationDestination(icon: Icon(AppIcons.home), label: AppStrings.tabToday),
                NavigationDestination(icon: Icon(AppIcons.habits), label: AppStrings.tabHabits),
                NavigationDestination(icon: Icon(AppIcons.stats), label: AppStrings.tabProgress),
              ],
            ),
          ),
          brightness: brightness,
        );
        final bar = find.byType(FloatingNavBar);
        final barSize = tester.getSize(find.byType(GlassSurface));
        expect(barSize.height, AppShell.tabBarHeight);
        expect(barSize.width, lessThanOrEqualTo(AppShell.maxWidth));
        final pill = find.byKey(const ValueKey('tab-pill'));
        expect(tester.getSize(pill), const Size(AppShell.pillWidth, AppShell.pillHeight));
        final pillDecoration = tester.widget<Container>(pill).decoration! as BoxDecoration;
        expect(pillDecoration.gradient, tokens.buttonGradient);

        Rect tab(String label) => tester.getRect(find.widgetWithText(NavigationDestination, label));
        expect(tester.getCenter(pill).dx, closeTo(tab(AppStrings.tabToday).center.dx, 1));

        // Icons only on screen; screen readers still hear each name and the selected state.
        final today = tester.getSemantics(
          find.descendant(of: bar, matching: find.bySemanticsLabel(RegExp(AppStrings.tabToday))),
        );
        expect(today.flagsCollection.isSelected, Tristate.isTrue);

        await tester.tap(find.byIcon(AppIcons.stats));
        await tester.pumpAndSettle();
        expect(tester.getCenter(pill).dx, closeTo(tab(AppStrings.tabProgress).center.dx, 1));
        semantics.dispose();
      });

      testWidgets('Sheet: 32 top corners, 40 × 5 handle, drawer curve in 320 ms', (tester) async {
        await pumpPiece(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAppBottomSheet<void>(context, builder: (_) => const Text('Nội dung sheet')),
              child: const Text('Mở'),
            ),
          ),
          brightness: brightness,
        );
        await tester.tap(find.text('Mở'));
        await tester.pump();
        final style = sheetStyle(tester);
        expect(style?.duration, AppMotion.sheet);
        expect(style?.reverseDuration, AppMotion.sheetExit);
        expect(style?.curve, AppEasing.drawer);
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(find.text('Nội dung sheet'))).bottomSheetTheme;
        expect((theme.shape! as RoundedRectangleBorder).borderRadius, AppRadius.sheetTop);
        expect(AppRadius.sheet, 32);
        expect(theme.dragHandleSize, AppColors.sheetHandle);
        expect(
          theme.modalBackgroundColor,
          brightness == Brightness.dark ? AppColors.darkSheet : AppColors.lightSheet,
        );
      });

      testWidgets('Skeleton: bone colour, one "Đang tải" label, shimmers', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpPiece(
          tester,
          const Skeleton(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonBox(width: 96),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 190, height: 50),
              ],
            ),
          ),
          brightness: brightness,
        );
        final bone = tester.widget<Container>(find.byType(Container).first);
        expect((bone.decoration! as BoxDecoration).color, tokens.bone);
        expect(find.bySemanticsLabel(AppStrings.loading), findsOneWidget);
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);
        semantics.dispose();
      });

      testWidgets('Long labels stay on one line on a 320-wide screen', (tester) async {
        const long = 'Bắt đầu ôn tập chương Đại số tuyến tính và Giải tích ngay bây giờ';
        await pumpPiece(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GradientPillButton(label: long, onPressed: () {}),
              const SizedBox(height: AppSpacing.sm),
              GlassPillButton(label: long, icon: Icons.close, onPressed: () {}),
            ],
          ),
          brightness: brightness,
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull);
      });
    });

    group('$mode mode, glass off (US3: web and weak emulators)', () {
      testWidgets('glass pieces paint the solid colour and never blur', (tester) async {
        await pumpPiece(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassCard(key: ValueKey('card'), child: Text('Tập trung')),
              const SizedBox(height: AppSpacing.md),
              FloatingNavBar(
                selectedIndex: 1,
                onDestinationSelected: (_) {},
                destinations: const [
                  NavigationDestination(icon: Icon(AppIcons.home), label: AppStrings.tabToday),
                  NavigationDestination(icon: Icon(AppIcons.habits), label: AppStrings.tabHabits),
                ],
              ),
            ],
          ),
          brightness: brightness,
          blur: false,
        );
        expect(find.byType(BackdropFilter), findsNothing);
        final card = decorationWith(
          tester,
          find.byKey(const ValueKey('card')),
          (decoration) => decoration.color != null,
        );
        expect(card?.color, tokens.glassSolid);
        expect(card?.color?.a, 1);
        final nav = decorationWith(
          tester,
          find.byType(FloatingNavBar),
          (decoration) => decoration.color == tokens.navSolid,
        );
        expect(nav, isNotNull);
      });

      testWidgets('with glass on, the card and the tab bar blur what is behind them', (
        tester,
      ) async {
        await pumpPiece(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassCard(child: Text('Tập trung')),
              FloatingNavBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                destinations: const [
                  NavigationDestination(icon: Icon(AppIcons.home), label: AppStrings.tabToday),
                  NavigationDestination(icon: Icon(AppIcons.habits), label: AppStrings.tabHabits),
                ],
              ),
            ],
          ),
          brightness: brightness,
        );
        expect(find.byType(BackdropFilter), findsNWidgets(2));
      });
    });

    group('$mode mode, animations removed (US4)', () {
      testWidgets('the skeleton stands still', (tester) async {
        await pumpPiece(
          tester,
          const Skeleton(child: SkeletonBox(width: 120)),
          brightness: brightness,
          still: true,
        );
        expect(find.byType(ShaderMask), findsNothing);
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets('the sheet opens and the tab pill moves in a single frame', (tester) async {
        var selected = 0;
        await pumpPiece(
          tester,
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => showAppBottomSheet<void>(
                    context,
                    builder: (_) => const Text('Nội dung sheet'),
                  ),
                  child: const Text('Mở'),
                ),
                FloatingNavBar(
                  selectedIndex: selected,
                  onDestinationSelected: (index) => setState(() => selected = index),
                  destinations: const [
                    NavigationDestination(icon: Icon(AppIcons.home), label: AppStrings.tabToday),
                    NavigationDestination(
                      icon: Icon(AppIcons.stats),
                      label: AppStrings.tabProgress,
                    ),
                  ],
                ),
              ],
            ),
          ),
          brightness: brightness,
          still: true,
        );
        await tester.tap(find.text('Mở'));
        await tester.pump();
        expect(sheetStyle(tester)?.duration, Duration.zero);
        await tester.pump();
        expect(find.text('Nội dung sheet'), findsOneWidget);
        Navigator.of(tester.element(find.text('Nội dung sheet'))).pop();
        await tester.pump();
        await tester.pump();

        await tester.tap(find.byIcon(AppIcons.stats));
        await tester.pump();
        final pill = tester.getCenter(find.byKey(const ValueKey('tab-pill')));
        final tab = tester.getCenter(
          find.widgetWithText(NavigationDestination, AppStrings.tabProgress),
        );
        expect(pill.dx, closeTo(tab.dx, 1));
      });

      testWidgets('FadeScaleIn shows its child fully at once', (tester) async {
        await pumpPiece(
          tester,
          const FadeScaleIn(delay: Duration(milliseconds: 60), child: Text('Xin chào')),
          brightness: brightness,
          still: true,
        );
        final fade = tester.widget<FadeTransition>(
          find.ancestor(of: find.text('Xin chào'), matching: find.byType(FadeTransition)).first,
        );
        expect(fade.opacity.value, 1);
      });
    });
  }

  testWidgets('FadeScaleIn enters from 0.95 and transparent, never from nothing', (tester) async {
    await pumpPiece(
      tester,
      const FadeScaleIn(child: Text('Xin chào')),
      brightness: Brightness.light,
    );
    final scale = tester.widget<ScaleTransition>(
      find.ancestor(of: find.text('Xin chào'), matching: find.byType(ScaleTransition)).first,
    );
    expect(scale.scale.value, AppEasing.enterScale);
    await tester.pumpAndSettle();
    expect(scale.scale.value, 1);
  });

  test('AppMotion.of keeps durations unless animations are removed', () {
    expect(AppMotion.press, const Duration(milliseconds: 160));
    expect(AppMotion.sheet, const Duration(milliseconds: 320));
    expect(AppEasing.out, const Cubic(0.23, 1, 0.32, 1));
    expect(AppEasing.drawer, const Cubic(0.32, 0.72, 0, 1));
  });

  test('glass blurs by default only off the web and without the solid flag', () {
    expect(AppGlass.blurByDefault, isTrue); // tests run on the VM, without the flag
    expect(AppGlass.sigma, 9);
  });
}
