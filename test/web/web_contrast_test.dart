// 5.2 Contrast of the web colours in both themes (spec 038 T151, WCAG 2.1 AA): 4.5 to 1 for text,
// 3 to 1 for the focus ring and for what tells a control's state apart.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/groups.dart';
import 'package:focus_app/theme/web_theme.dart';
import 'package:focus_app/web/dizzy/dizzy_art.dart';
import 'package:focus_app/web/dizzy/dizzy_expression.dart';
import 'package:focus_app/web/groups/web_group_parts.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  return .2126 * channel(c.r) + .7152 * channel(c.g) + .0722 * channel(c.b);
}

double _ratio(Color a, Color b) {
  final x = _luminance(a);
  final y = _luminance(b);
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  // The graduation cap is dark navy; on the night sea only its rim tells it apart (FR-079).
  test('the cap of Dizzy has a rim that can be seen on the night sea', () {
    final rim = Color(0xFF000000 | int.parse(DizzyArt.capRim.substring(1), radix: 16));
    // The sky and the water of WebSeaHero at night, lightest and darkest.
    for (final sea in const [0xFF0B1840, 0xFF1B2F78, 0xFF16328F, 0xFF0A1A55]) {
      expect(_ratio(rim, Color(sea)), greaterThanOrEqualTo(3), reason: sea.toRadixString(16));
    }
    expect(DizzyArt.accessory(DizzyAccessory.cap, dark: true), contains(DizzyArt.capRim));
    expect(DizzyArt.accessory(DizzyAccessory.cap), isNot(contains(DizzyArt.capRim)));
  });

  for (final (theme, p) in [('light', WebPalette.light), ('dark', WebPalette.dark)]) {
    final surfaces = {
      'page': p.bg,
      'sheet': p.sheet,
      'tint on sheet': Color.alphaBlend(p.blueTint, p.sheet),
      'tint on page': Color.alphaBlend(p.blueTint, p.bg),
    };

    test('text is readable, $theme', () {
      final low = <String>[];
      void check(String what, Color fg, Color bg, [double need = 4.5]) {
        final r = _ratio(fg, bg);
        if (r < need) low.add('$what ${r.toStringAsFixed(2)} < $need');
      }

      for (final MapEntry(key: name, value: surface) in surfaces.entries) {
        check('ink on $name', p.ink, surface);
        check('ink2 on $name', p.ink2, surface);
      }
      for (final name in ['page', 'sheet']) {
        check('blue on $name', p.blue, surfaces[name]!);
        check('warn on $name', p.warn, surfaces[name]!);
      }
      check('button', p.onButton, p.button);
      check('accent button', p.onLamp, p.lamp);
      check('on night', p.onNight, p.night);
      check('on night2', p.onNight, p.night2);
      for (final color in GroupColor.values) {
        check('group badge ${color.name}', const Color(0xFFFFFFFF), webGroupColor(color));
      }
      expect(low, isEmpty);
    });

    test('state and focus can be seen, $theme', () {
      final low = <String>[];
      void check(String what, Color a, Color b) {
        final r = _ratio(a, b);
        if (r < 3) low.add('$what ${r.toStringAsFixed(2)} < 3');
      }

      for (final MapEntry(key: name, value: surface) in surfaces.entries) {
        check('focus ring on $name', p.blue, surface);
      }
      check('open tab icon', p.activeIcon, p.button);
      check('switch on', p.blue, p.sheet);
      check('switch off', p.ink2, p.sheet);
      expect(low, isEmpty);
    });

    test('a text field has an edge that can be seen, $theme', () {
      final data = theme == 'light' ? WebTheme.light() : WebTheme.dark();
      for (final border in [
        data.inputDecorationTheme.border,
        data.inputDecorationTheme.enabledBorder,
      ]) {
        final color = (border! as OutlineInputBorder).borderSide.color;
        for (final MapEntry(key: name, value: surface) in surfaces.entries) {
          expect(_ratio(color, surface), greaterThanOrEqualTo(3), reason: name);
        }
      }
    });
  }
}
