// 5.2 Readability of the theme's colour pairs (spec 033 fix of 031-T013 and 032-T014 findings):
// text on every container colour reaches WCAG AA (4.5:1) in light and dark.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG contrast of two opaque colours.
double contrast(Color a, Color b) {
  final high = math.max(a.computeLuminance(), b.computeLuminance());
  final low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    final scheme = theme.colorScheme;

    test('$name: text reads on every container', () {
      for (final (pair, text, container) in [
        ('primary', scheme.onPrimaryContainer, scheme.primaryContainer),
        ('secondary', scheme.onSecondaryContainer, scheme.secondaryContainer),
        ('tertiary', scheme.onTertiaryContainer, scheme.tertiaryContainer),
        ('error', scheme.onErrorContainer, scheme.errorContainer),
      ]) {
        expect(contrast(text, container), greaterThanOrEqualTo(4.5), reason: pair);
      }
    });

    test('$name: a selected quiz answer keeps its text and hint readable', () {
      expect(scheme.secondaryContainer, isNot(scheme.secondary));
      for (final text in [scheme.onSurface, scheme.onSurfaceVariant]) {
        expect(contrast(text, scheme.secondaryContainer), greaterThanOrEqualTo(4.5));
      }
      // The check mark and the badge stand out on the card.
      expect(contrast(scheme.secondary, scheme.secondaryContainer), greaterThanOrEqualTo(3));
    });

    test('$name: the countdown disc keeps its text readable over any water', () {
      // The disc lets a little of the scene through; the worst cases are black and white.
      for (final behind in [Colors.black, Colors.white]) {
        final disc = Color.alphaBlend(
          scheme.surface.withValues(alpha: AppMascot.focusDiscAlpha),
          behind,
        );
        expect(contrast(scheme.onSurfaceVariant, disc), greaterThanOrEqualTo(4.5));
        expect(contrast(scheme.onSurface, disc), greaterThanOrEqualTo(4.5));
      }
    });
  }
}
