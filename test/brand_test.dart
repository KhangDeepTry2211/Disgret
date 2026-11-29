// 5.2 Brand (spec 008): logo C2 drawn from one SVG; the "Sea glass" colours (spec 026) with
// readable contrast in light and dark mode.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/app_logo.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('Logo (FR-001)', () {
    setUp(openMemoryBoxes);
    tearDown(() async => Hive.close());

    testWidgets('is drawn from the SVG and keeps its screen-reader label', (tester) async {
      await pumpStandalone(tester, const Scaffold(body: Center(child: AppLogo(size: 64))));

      final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(picture.bytesLoader, isA<SvgAssetLoader>());
      expect((picture.bytesLoader as SvgAssetLoader).assetName, 'assets/branding/logo.svg');
      expect(find.bySemanticsLabel('Logo DisGret'), findsOneWidget);
    });
  });

  group('"Sea glass" colours (spec 026, tokens.json)', () {
    final light = AppTheme.light.colorScheme;
    final dark = AppTheme.dark.colorScheme;

    test('the main colours come from the redesign tokens', () {
      expect(light.surface, const Color(0xFFE9F1FA));
      expect(light.onSurface, const Color(0xFF0B0F17));
      expect(light.onSurfaceVariant, const Color(0xFF3F506B));
      expect(light.primary, const Color(0xFF0B4F9C));
      expect(dark.surface, const Color(0xFF06090F));
      expect(dark.onSurface, const Color(0xFFE8F1FF));
      expect(dark.onSurfaceVariant, const Color(0xFFA9B8D0));
      expect(dark.primary, const Color(0xFF1A6BCB));
      expect(dark.secondary, const Color(0xFF4CC9F0));
      expect(AppTokens.light.buttonGradient.colors, const [Color(0xFF1A6BCB), Color(0xFF0B4F9C)]);
      expect(AppTokens.dark.buttonGradient.colors, const [Color(0xFF2272D4), Color(0xFF164FA8)]);
      // Brand stays navy until phase 2 (logo, launcher, splash, colors.xml).
      expect(AppColors.brand, const Color(0xFF1C2469));
      expect(AppColors.sun, const Color(0xFFFFC93C));
    });

    test('the themes carry their tokens', () {
      expect(AppTheme.light.extension<AppTokens>(), same(AppTokens.light));
      expect(AppTheme.dark.extension<AppTokens>(), same(AppTokens.dark));
    });

    test('button text is readable on the main colour and on both gradient ends', () {
      expect(contrast(light.onPrimary, light.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(dark.onPrimary, dark.primary), greaterThanOrEqualTo(4.5));
      for (final tokens in const [AppTokens.light, AppTokens.dark]) {
        expect(contrast(AppColors.white, tokens.gradientStart), greaterThanOrEqualTo(4.5));
        expect(contrast(AppColors.white, tokens.gradientEnd), greaterThanOrEqualTo(4.5));
      }
    });

    test('text, muted text and links are readable on the page and on solid glass', () {
      for (final (scheme, tokens) in [(light, AppTokens.light), (dark, AppTokens.dark)]) {
        for (final background in [scheme.surface, tokens.glassSolid, tokens.navSolid]) {
          expect(contrast(scheme.onSurface, background), greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.onSurfaceVariant, background), greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.secondary, background), greaterThanOrEqualTo(4.5));
        }
      }
    });

    test('rings, progress and control outlines reach 3:1 (accent and line2 darkened)', () {
      for (final scheme in [light, dark]) {
        expect(contrast(scheme.tertiary, scheme.surface), greaterThanOrEqualTo(3));
        expect(contrast(scheme.tertiary, scheme.surfaceContainer), greaterThanOrEqualTo(3));
        expect(contrast(scheme.outline, scheme.surface), greaterThanOrEqualTo(3));
      }
    });

    test('white text is readable on the night sky and on the primary pill', () {
      for (final header in const [
        AppColors.navyDeep,
        AppColors.navy,
        AppColors.darkHeaderStart,
        AppColors.darkHeaderEnd,
        AppColors.navyButtonEnd,
        AppColors.darkButtonEnd,
      ]) {
        expect(contrast(AppColors.onNavy, header), greaterThanOrEqualTo(4.5));
      }
    });

    test('text on the sun highlight is readable', () {
      expect(contrast(AppColors.onSun, AppColors.sun), greaterThanOrEqualTo(4.5));
    });
  });

  group('Nunito (spec 026)', () {
    final text = AppTheme.light.textTheme;

    double weightOf(TextStyle? style) =>
        style!.fontVariations!.firstWhere((variation) => variation.axis == 'wght').value;

    test('one rounded family: headings 800, titles and labels 700, text 600', () {
      expect(AppFonts.heading, 'Nunito');
      expect(AppFonts.body, 'Nunito');
      expect(text.headlineSmall?.fontFamily, AppFonts.heading);
      expect(weightOf(text.headlineSmall), 800);
      expect(weightOf(text.displaySmall), 800);
      expect(text.titleMedium?.fontFamily, AppFonts.heading);
      expect(weightOf(text.titleMedium), 700);
      expect(text.bodyMedium?.fontFamily, AppFonts.body);
      expect(weightOf(text.bodyMedium), 600);
      expect(weightOf(text.labelLarge), 700);
    });
  });
}
