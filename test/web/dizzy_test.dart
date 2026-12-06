// 3.5 Dizzy of the web app (spec 038, phase 1): seven expressions, accessories, motion rules.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/web_theme.dart';
import 'package:focus_app/web/dizzy/dizzy_art.dart';
import 'package:focus_app/web/dizzy/dizzy_expression.dart';
import 'package:focus_app/web/dizzy/dizzy_view.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

Widget _host(Widget child) => MaterialApp(
  theme: WebTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('art', () {
    test('every expression has layers that are valid SVG documents', () {
      for (final e in DizzyExpression.values) {
        for (final layer in [
          DizzyArt.glow(e),
          DizzyArt.lamp(e),
          DizzyArt.body(e),
          DizzyArt.eyes(e),
          DizzyArt.face(e),
        ]) {
          expect(layer, startsWith('<svg'));
          expect(layer, endsWith('</svg>'));
          expect(layer, contains('viewBox="0 0 130 130"'));
        }
      }
    });

    test('eyes differ from one expression to the next', () {
      final eyes = {for (final e in DizzyExpression.values) DizzyArt.eyes(e)};
      expect(eyes, hasLength(DizzyExpression.values.length));
    });

    test('cheerful and sleeping eyes do not blink', () {
      expect(DizzyArt.blinks(DizzyExpression.cheer), isFalse);
      expect(DizzyArt.blinks(DizzyExpression.sleep), isFalse);
      expect(DizzyArt.blinks(DizzyExpression.calm), isTrue);
    });

    test('each accessory draws something', () {
      for (final a in DizzyAccessory.values) {
        expect(DizzyArt.accessory(a), contains('<'));
      }
    });
  });

  group('view', () {
    testWidgets('names its expression for screen readers in Vietnamese', (tester) async {
      stillAnimations(tester);
      for (final e in DizzyExpression.values) {
        await tester.pumpWidget(_host(DizzyView(expression: e)));
        await tester.pump();
        expect(find.bySemanticsLabel('Dizzy, cá đèn lồng, đang ${e.state}'), findsOneWidget);
      }
    });

    testWidgets('moves when animations are on', (tester) async {
      await tester.pumpWidget(_host(const DizzyView(expression: DizzyExpression.calm)));
      await tester.pump(const Duration(milliseconds: 500));

      expect(SchedulerBinding.instance.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is still when the system turns animations off', (tester) async {
      stillAnimations(tester);
      await tester.pumpWidget(
        _host(
          const DizzyView(expression: DizzyExpression.angry, accessories: {DizzyAccessory.cap}),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });

    testWidgets('is still when asked not to animate', (tester) async {
      await tester.pumpWidget(
        _host(const DizzyView(expression: DizzyExpression.sleep, animate: false)),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });

    testWidgets('every expression and accessory draws without errors, still and moving', (
      tester,
    ) async {
      for (final moving in [false, true]) {
        for (final e in DizzyExpression.values) {
          await tester.pumpWidget(
            _host(
              DizzyView(
                expression: e,
                accessories: DizzyAccessory.values.toSet(),
                animate: moving,
                size: 140,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 700));
          expect(tester.takeException(), isNull, reason: '${e.name} moving=$moving');
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('fonts', () {
    // Every precomposed Vietnamese letter, lower and upper case.
    const letters =
        'aàáảãạăằắẳẵặâầấẩẫậbcdđeèéẻẽẹêềếểễệghiìíỉĩịklmnoòóỏõọôồốổỗộơờớởỡợpqrstuùúủũụưừứửữựvxyỳýỷỹỵ';
    final codes = {...letters.runes, ...letters.toUpperCase().runes};

    Set<int> covered(String path) => _cmapCodePoints(File(path).readAsBytesSync());

    test('Bricolage Grotesque has every Vietnamese letter', () {
      final have = covered('assets/fonts/BricolageGrotesque-Variable.ttf');
      expect(codes.where((c) => !have.contains(c)).map(String.fromCharCode).toList(), isEmpty);
    });

    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      test('Be Vietnam Pro $weight has every Vietnamese letter', () {
        final have = covered('assets/fonts/BeVietnamPro-$weight.ttf');
        expect(codes.where((c) => !have.contains(c)).map(String.fromCharCode).toList(), isEmpty);
      });
    }
  });
}

/// The code points a TrueType font maps to glyphs (cmap formats 4 and 12).
Set<int> _cmapCodePoints(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final tables = data.getUint16(4);
  int? cmap;
  for (var i = 0; i < tables; i++) {
    final entry = 12 + i * 16;
    if (String.fromCharCodes(bytes.sublist(entry, entry + 4)) == 'cmap') {
      cmap = data.getUint32(entry + 8);
    }
  }
  expect(cmap, isNotNull);
  final out = <int>{};
  final count = data.getUint16(cmap! + 2);
  for (var i = 0; i < count; i++) {
    final sub = cmap + data.getUint32(cmap + 4 + i * 8 + 4);
    final format = data.getUint16(sub);
    if (format == 4) {
      final segX2 = data.getUint16(sub + 6);
      final ends = sub + 14;
      final starts = ends + segX2 + 2;
      final deltas = starts + segX2;
      final ranges = deltas + segX2;
      for (var s = 0; s < segX2 ~/ 2; s++) {
        final end = data.getUint16(ends + s * 2);
        final start = data.getUint16(starts + s * 2);
        final delta = data.getInt16(deltas + s * 2);
        final rangeOffset = data.getUint16(ranges + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          var glyph = 0;
          if (rangeOffset == 0) {
            glyph = (c + delta) & 0xFFFF;
          } else {
            final at = ranges + s * 2 + rangeOffset + (c - start) * 2;
            glyph = data.getUint16(at);
            if (glyph != 0) glyph = (glyph + delta) & 0xFFFF;
          }
          if (glyph != 0) out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = data.getUint32(sub + 12);
      for (var g = 0; g < groups; g++) {
        final start = data.getUint32(sub + 16 + g * 12);
        final end = data.getUint32(sub + 20 + g * 12);
        final glyph = data.getUint32(sub + 24 + g * 12);
        if (glyph == 0 && start == 0) continue;
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}
