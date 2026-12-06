// The page behind glass (lead's choice after the UI/UX review, 2026-12-06: "Nước nông"): one calm
// wash from pale sea blue at the top to near white at the bottom, navy to near black in dark mode,
// in place of the four soft blobs. Text, outlines and the accent keep their contrast all the way.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG contrast of two opaque colours.
double contrast(Color a, Color b) {
  final high = math.max(a.computeLuminance(), b.computeLuminance());
  final low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  for (final (name, theme, tokens, text, secondary, outline, accent) in [
    (
      'light',
      AppTheme.light,
      AppTokens.light,
      AppColors.lightText,
      AppColors.lightTextSecondary,
      AppColors.lightOutline,
      AppColors.lightAccent,
    ),
    (
      'dark',
      AppTheme.dark,
      AppTokens.dark,
      AppColors.darkText,
      AppColors.darkTextSecondary,
      AppColors.darkOutline,
      AppColors.darkAccent,
    ),
  ]) {
    testWidgets('$name: the page is one wash from top to bottom, with no blobs', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const SkyBackdrop(child: SizedBox.expand()),
        ),
      );

      final gradients = [
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(of: find.byType(SkyBackdrop), matching: find.byType(DecoratedBox)),
        ))
          if (box.decoration case BoxDecoration(:final gradient?)) gradient,
      ];
      expect(gradients.whereType<RadialGradient>(), isEmpty);
      expect(gradients, hasLength(1));
      final wash = gradients.single as LinearGradient;
      expect(wash.begin, Alignment.topCenter);
      expect(wash.end, Alignment.bottomCenter);
      expect(wash.colors, [tokens.pageTop, tokens.pageBottom]);
    });

    test('$name: text, outlines and the accent read at the top and at the bottom', () {
      for (final page in [tokens.pageTop, tokens.pageBottom]) {
        expect(contrast(text, page), greaterThanOrEqualTo(4.5));
        expect(contrast(secondary, page), greaterThanOrEqualTo(4.5));
        expect(contrast(outline, page), greaterThanOrEqualTo(3));
        expect(contrast(accent, page), greaterThanOrEqualTo(3));
      }
    });
  }
}
