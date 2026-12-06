// 3.5 Reference pictures of spec 032: Diji's four drawings, the return sheet (day and late night),
// the clip, the way back and the settings, light and dark. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/diji_settings.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/diji/diji_sheet.dart';
import 'package:focus_app/widgets/diji/diji_view.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../test_helpers.dart';

const Size _board = Size(390, 844);

void main() {
  // A fixed afternoon: the pictures do not change with the day.
  final now = DateTime(2026, 11, 29, 15);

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

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('Diji and the sheets, $name', (tester) async {
      tester.view.physicalSize = _board;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      stillAnimations(tester);

      Future<void> shot(String picture, Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            home: Scaffold(
              body: SkyBackdrop(child: Center(child: child)),
            ),
          ),
        );
        await settle(tester);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('diji_${picture}_$name.png'));
      }

      await shot(
        'states',
        Wrap(
          alignment: WrapAlignment.center,
          children: [for (final state in DijiState.values) DijiView(state: state, width: 150)],
        ),
      );
      for (final (picture, late) in [('sheet', false), ('sheet_late', true)]) {
        await shot(
          picture,
          Builder(
            builder: (context) => Material(
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: DijiSheet(
                  away: const Duration(minutes: 5),
                  settings: const DijiSettings(),
                  lateNight: late,
                ),
              ),
            ),
          ),
        );
      }
    });
  }

  group('screens', () {
    setUp(() async {
      await openMemoryBoxes();
      VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.family], preferredReelLength: 30),
      );
      await GoalRepository().save(
        const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'),
      );
      await HabitRepository().save(
        Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 25, startDate: now),
      );
    });

    tearDown(() async => Hive.close());

    for (final brightness in Brightness.values) {
      testWidgets('clip, way back and settings, ${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(
          tester,
          size: _board,
          clock: () => now,
          native: FakeNativeBridge(notification: false),
        );
        final app = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
        app
            .read(focusSessionProvider.notifier)
            .start(habit: HabitRepository().getAll().single, minutes: 25);

        for (final (picture, route) in [
          ('pick', AppRoutes.dijiPick),
          ('back', AppRoutes.dijiBack),
          ('settings', AppRoutes.dijiSettings),
        ]) {
          app.read(routerProvider).go(route);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await settle(tester);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('diji_${picture}_${brightness.name}.png'),
          );
        }
        app.read(focusSessionProvider.notifier).reset();
      });
    }
  });
}
