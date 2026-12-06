// 5.4 Reference pictures of the web shell (spec 038, phase 1): the shell light and dark at 1440 and
// 800 px, and the Dizzy expression sheet. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/web/shell/web_shell.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';

import '../test_helpers.dart';
import '../web/web_test_helpers.dart';

void main() {
  setUpAll(() async {
    // Fonts declared in pubspec.yaml are not loaded by flutter_test on its own.
    Future<void> load(String family, List<String> assets) async {
      final loader = FontLoader(family);
      for (final asset in assets) {
        loader.addFont(rootBundle.load('assets/fonts/$asset'));
      }
      await loader.load();
    }

    await load('Bricolage Grotesque', ['BricolageGrotesque-Variable.ttf']);
    await load('Be Vietnam Pro', [
      'BeVietnamPro-Regular.ttf',
      'BeVietnamPro-Medium.ttf',
      'BeVietnamPro-SemiBold.ttf',
      'BeVietnamPro-Bold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  /// SVG assets decode asynchronously.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  // One picture per screen, with a seeded week and without data (spec 038 T038).
  const screens = {
    'today': WebRoutes.today,
    'focus': WebRoutes.focus,
    'plan': WebRoutes.plan,
    'stats': WebRoutes.stats,
    'shop': WebRoutes.shop,
  };
  for (final brightness in Brightness.values) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key}, ${brightness.name}', (tester) async {
        await seedStudyWeek();
        await pumpWeb(tester, size: const Size(1440, 1100), platformBrightness: brightness);
        GoRouter.of(tester.element(find.byType(WebShell))).go(entry.value);
        await settle(tester);
        await expectLater(
          find.byType(WebShell),
          matchesGoldenFile('web_${entry.key}_${brightness.name}.png'),
        );
      });
    }
  }

  for (final brightness in Brightness.values) {
    for (final size in [desktop, narrow]) {
      final name = '${brightness.name}_${size.width.toInt()}';
      testWidgets('shell, $name', (tester) async {
        await pumpWeb(tester, size: size, platformBrightness: brightness);
        await settle(tester);
        await expectLater(find.byType(WebShell), matchesGoldenFile('web_shell_$name.png'));
      });
    }

    testWidgets('Dizzy expressions, ${brightness.name}', (tester) async {
      await pumpWeb(tester, size: const Size(1440, 1000), platformBrightness: brightness);
      GoRouter.of(tester.element(find.byType(WebShell))).go(WebRoutes.dizzy);
      await settle(tester);
      await expectLater(
        find.byType(WebShell),
        matchesGoldenFile('web_dizzy_expressions_${brightness.name}.png'),
      );
    });
  }
}
