// 3.1 Reference pictures of the night focus screen in Gret's sea (spec 033 fix): the water line
// passes behind the countdown, which stays readable on its disc. Windows only, like the others.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/data/repositories/study_place_repository.dart';
import 'package:focus_app/data/study_place.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../test_helpers.dart';

void main() {
  final night = DateTime(2026, 11, 29, 22);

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
    await StudyPlaceRepository().save(StudyPlace.sea);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 25, startDate: night),
    );
  });

  tearDown(() async => Hive.close());

  testWidgets('the night countdown in the sea', (tester) async {
    await pumpApp(tester, size: const Size(390, 844), clock: () => night);
    final app = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    app
        .read(focusSessionProvider.notifier)
        .start(habit: HabitRepository().getAll().single, minutes: 25);
    app.read(routerProvider).go(AppRoutes.focus);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const ValueKey('focus-clock-disc')), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('focus_sea_night.png'));
    app.read(focusSessionProvider.notifier).reset();
  });
}
