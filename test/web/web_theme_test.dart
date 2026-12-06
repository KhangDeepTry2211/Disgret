// 5.2 Web theme (spec 038): contrast of the two palettes and the rule "no dart:io on the web".
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/web_theme.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

Color _over(Color top, Color under) => Color.alphaBlend(top, under);

void main() {
  for (final (name, p) in [('light', WebPalette.light), ('dark', WebPalette.dark)]) {
    group('contrast, $name', () {
      test('body text reads on the page and on cards (4.5:1)', () {
        expect(_contrast(p.ink, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.sheet), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink2, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink2, p.sheet), greaterThanOrEqualTo(4.5));
      });

      test('buttons and links read (4.5:1)', () {
        expect(_contrast(p.onButton, p.button), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onLamp, p.lamp), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.blue, p.sheet), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.blue, _over(p.blueTint, p.sheet)), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onNight, p.night), greaterThanOrEqualTo(4.5));
      });

      test('the lantern icon on the active tab and the focus ring are visible (3:1)', () {
        expect(_contrast(p.activeIcon, p.button), greaterThanOrEqualTo(3));
        expect(_contrast(p.blue, p.bg), greaterThanOrEqualTo(3));
        expect(_contrast(p.warn, p.sheet), greaterThanOrEqualTo(3));
      });

      test('the four heat steps are all different', () {
        expect(p.heat.toSet(), hasLength(4));
      });
    });
  }

  test('web code never imports dart:io (it would break in a browser)', () {
    final files = [
      File('lib/theme/web_theme.dart'),
      File('lib/l10n/web_strings.dart'),
      ...Directory('lib/web').listSync(recursive: true).whereType<File>(),
    ];
    for (final file in files.where((f) => f.path.endsWith('.dart'))) {
      expect(file.readAsStringSync(), isNot(contains('dart:io')), reason: file.path);
    }
  });

  test('web screens take colours from the palette, not literals', () {
    final screens = [
      ...Directory('lib/web/screens').listSync(recursive: true).whereType<File>(),
      ...Directory('lib/web/shell').listSync(recursive: true).whereType<File>(),
    ];
    final literal = RegExp(r'Color\(0x[0-9A-Fa-f]{8}\)');
    for (final file in screens) {
      // The transparent colour is not a palette colour.
      final text = file.readAsStringSync().replaceAll('Color(0x00000000)', '');
      expect(literal.hasMatch(text), isFalse, reason: file.path);
    }
  });
}
