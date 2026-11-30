// 5.3 Widget tests for the painted environments and the day or night band on Hôm nay (spec 028).
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/environment/environment_scene.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

Future<void> _pumpScene(WidgetTester tester, SceneKind kind, {bool still = false}) async {
  if (still) stillAnimations(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: SizedBox(
        width: 390,
        height: 500,
        child: EnvironmentScene(kind: kind, child: const Text('Nội dung')),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('EnvironmentScene', () {
    for (final kind in SceneKind.values) {
      testWidgets('${kind.name} is painted by code, with its child and a moving layer', (
        tester,
      ) async {
        await _pumpScene(tester, kind);

        expect(
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ScenePainter),
          findsOneWidget,
        );
        expect(find.byType(Image), findsNothing, reason: 'No bitmap');
        expect(find.text('Nội dung'), findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);
        // Half a loop later the other way back: nothing throws on any frame.
        await tester.pump(AppScene.loop ~/ 2);
        await tester.pump(AppScene.loop ~/ 4);
        expect(tester.takeException(), isNull);
      });

      testWidgets('${kind.name} stands still with animations removed', (tester) async {
        await _pumpScene(tester, kind, still: true);
        expect(tester.hasRunningAnimations, isFalse);
      });
    }

    test('A loop lasts at most 6 seconds', () {
      expect(AppScene.loop, lessThanOrEqualTo(const Duration(seconds: 6)));
    });
  });

  group('Hôm nay band', () {
    setUp(() async {
      await openMemoryBoxes();
      await ProfileRepository().completeOnboarding(
        const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
      );
    });
    tearDown(() async => Hive.close());

    Future<void> open(WidgetTester tester, Brightness brightness, DateTime Function() clock) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester, size: const Size(390, 844), clock: clock);
    }

    bool isDay(WidgetTester tester) => tester.widget<SeaBand>(find.byType(SeaBand)).day;

    SystemUiOverlayStyle statusStyle(WidgetTester tester) => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find
              .ancestor(
                of: find.byType(SeaBand),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              )
              .first,
        )
        .value;

    for (final (name, brightness, hour, day) in [
      ('light, morning', Brightness.light, 9, true),
      ('light, 06:00', Brightness.light, 6, true),
      ('light, evening', Brightness.light, 18, false),
      ('light, before dawn', Brightness.light, 5, false),
      ('dark, morning', Brightness.dark, 9, false),
    ]) {
      testWidgets('$name: ${day ? 'day' : 'night'} sea', (tester) async {
        await open(tester, brightness, () => DateTime(2026, 11, 30, hour));

        expect(isDay(tester), day);
        expect(
          statusStyle(tester).statusBarIconBrightness,
          day ? Brightness.dark : Brightness.light,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('An open screen turns to night at 18:00', (tester) async {
      var now = DateTime(2026, 11, 30, 17, 59);
      await open(tester, Brightness.light, () => now);
      expect(isDay(tester), isTrue);

      now = DateTime(2026, 11, 30, 18);
      await tester.pump(const Duration(minutes: 1));

      expect(isDay(tester), isFalse);
    });
  });
}
