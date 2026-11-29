// 5.x Restyled screens (spec 027): screenshots in light and dark to compare with the boards in
// design/redesign-2026-11/screens/. Windows only, like design_system_golden_test.dart.
// Regenerate after an intended visual change: flutter test test/goldens --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/launch_overlay.dart';
import 'package:material_ui/material_ui.dart';

const Size _board = Size(390, 844);

/// Pumps [home] on a 390 × 844 phone with animations removed, so every frame is the end state.
Future<void> pumpBoard(
  WidgetTester tester,
  Widget home, {
  required ThemeData theme,
  List overrides = const [],
}) async {
  tester.view.physicalSize = _board;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (context, app) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: app!),
        home: home,
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('splash, $name', (tester) async {
      await pumpBoard(tester, const LaunchOverlay(child: SizedBox.shrink()), theme: theme);
      await tester.pump();
      await expectLater(find.byType(LaunchOverlay), matchesGoldenFile('splash_$name.png'));
    }, skip: !Platform.isWindows);
  }
}
