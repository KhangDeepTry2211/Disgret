// 5.2 Brand: the "Sea glass" colours (spec 026) with readable contrast in light and dark mode.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_fonts_loader.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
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

  group('notification icons (spec 033)', () {
    String drawing(String name) {
      final xml = File('android/app/src/main/res/drawable/$name.xml').readAsStringSync();
      return xml.substring(xml.indexOf('<vector'));
    }

    test('Reset break shows the same logo C as reminders and Diji', () {
      expect(drawing('ic_stat_disgret'), drawing('ic_stat_gret'));
    });

    test('Android tints them: white on transparent only', () {
      final colours = RegExp('Color="(#[0-9A-Fa-f]+)"')
          .allMatches(drawing('ic_stat_gret'))
          .map((match) => match.group(1)!.toUpperCase());
      expect(colours.toSet(), {'#FFFFFFFF'});
    });
  });

  group('Nunito (spec 026)', () {
    final text = AppTheme.light.textTheme;

    double weightOf(TextStyle? style) =>
        style!.fontVariations!.firstWhere((variation) => variation.axis == 'wght').value;

    test('the phone loads it, the web build has none of it', () {
      final pubspec = File('pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
      expect(pubspec, contains('- path: $phoneFontAsset\n      platforms: [android, ios]\n'));
      expect(pubspec, isNot(contains('family: Nunito')));
      expect(pubspec, isNot(contains('- assets/fonts/\n')));
      expect(File(phoneFontAsset).existsSync(), isTrue);
    });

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
