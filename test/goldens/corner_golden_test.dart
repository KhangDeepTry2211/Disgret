// 5.4 Reference pictures of spec 031: Gret của tôi, the three shop tabs, the wardrobe sheet and the
// buy sheet with enough and too few pearls, light and dark. Windows only, like the other goldens.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/gret_corner_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../test_helpers.dart';

const Size _board = Size(390, 844);

void main() {
  final now = DateTime(2026, 11, 29, 10);

  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final file = File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(() async {
    await openMemoryBoxes();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
    // 52 pearls left after what is owned, as on the boards.
    await SessionRepository().save(
      Session(
        id: 'study',
        habitId: 'h1',
        start: now,
        plannedMinutes: 25,
        focusedSeconds: (52 + 110) * 300,
        distractionCount: 0,
      ),
    );
    final corner = GretCornerRepository();
    await corner.saveOwned({'headphones', 'coral_scarf'});
    await corner.saveWorn({OutfitSlot.head: 'headphones', OutfitSlot.neck: 'coral_scarf'});
  });

  tearDown(() async => Hive.close());

  for (final brightness in Brightness.values) {
    testWidgets('Gret của tôi and the shop, ${brightness.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester, size: _board, clock: () => now);
      final app = find.byType(MaterialApp);

      Future<void> shot(String name) async {
        // SVG assets decode asynchronously.
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pumpAndSettle();
        await expectLater(app, matchesGoldenFile('corner_${name}_${brightness.name}.png'));
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tapAndSettle(tester, finder);
      }

      await tapAndSettle(tester, find.byTooltip(AppStrings.cornerOpen));
      await shot('mine');

      await tap(find.byKey(const ValueKey('corner-row-outfit')));
      await shot('wardrobe_sheet');
      // Close the sheet by tapping the dimmed page above it.
      await tester.tapAt(const Offset(10, 40));
      await tester.pumpAndSettle();

      await tap(find.text(AppStrings.cornerEnterShop));
      await shot('shop_outfits');

      await tap(find.byKey(const ValueKey('corner-item-sailor_hat')));
      await shot('buy_enough');
      await tap(find.text(AppStrings.cornerLater));

      await tap(find.byKey(const ValueKey('corner-item-life_vest')));
      await shot('buy_short');
      await tap(find.text(AppStrings.cornerLater));

      await tester.drag(find.byKey(const ValueKey('corner-outfit-list')), const Offset(0, 900));
      await tester.pumpAndSettle();
      await tap(find.text(AppStrings.cornerTabMascots));
      await shot('shop_mascots');

      await tap(find.text(AppStrings.cornerTabSea));
      await shot('shop_seas');
    });
  }
}
