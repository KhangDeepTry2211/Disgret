// 3.5 Reference pictures of spec 037: Cài đặt Dizzy with Kiên trì and the daily switch on, the Xem
// thử screen, and Dizzy's one-time messages, light and dark. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/diji_settings_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/diji/dizzy_notices.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

const Size _board = Size(390, 844);

void main() {
  final now = DateTime(2026, 12, 6, 15);

  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  /// SVG assets decode asynchronously.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  setUp(() async {
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
    );
  });

  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('settings and preview, $name', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await DijiSettingsRepository().save(
        const DijiSettings(tone: DijiTone.persistent, dailyStart: true, sendMinute: 450),
      );
      await pumpApp(tester, size: _board, clock: () => now, native: FakeNativeBridge());
      final app = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

      for (final (picture, route) in [
        ('settings', AppRoutes.dijiSettings),
        ('preview', AppRoutes.dijiPreview),
      ]) {
        app.read(routerProvider).go(route);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('dizzy_${picture}_$name.png'),
        );
      }
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('one-time messages, $name', (tester) async {
      tester.view.physicalSize = _board;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      stillAnimations(tester);
      await DijiSettingsRepository().save(
        const DijiSettings(dailyStart: true, toneBackNotice: true, lessNotice: true),
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
            home: const Scaffold(
              body: SkyBackdrop(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: SingleChildScrollView(child: DizzyNotices()),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('dizzy_notices_$name.png'));
    });
  }
}
