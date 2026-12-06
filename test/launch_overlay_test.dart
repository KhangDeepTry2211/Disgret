// 5.3 Màn chờ (spec 011 FR-003, FR-004; spec 027 Splash boards): the DisGret ring, name and
// tagline, Gret rising from the sea, then the screen fades into the app; with "remove animations"
// everything shows in place and the screen still goes away; it shows once per cold start.
// Lead's choice after the review (2026-12-06, "Gret lặn vào biển"): one navy with the system splash
// in both modes, the logo rising from where the system splash left it, Gret leaping out of the
// water with a splash, bubbles for the loading line, and the screen diving into the app.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/launch_providers.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/launch_overlay.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/ui/disgret_mark.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await openMemoryBoxes();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
  });
  tearDown(() async => Hive.close());

  final scene = find.byKey(LaunchOverlay.sceneKey);

  testWidgets('shows Gret, DisGret and the line, then goes away even without animations', (
    tester,
  ) async {
    await pumpApp(tester, launchScreen: true);

    expect(scene, findsOneWidget);
    expect(find.descendant(of: scene, matching: find.byType(GretView)), findsOneWidget);
    expect(find.descendant(of: scene, matching: find.text(AppStrings.appName)), findsOneWidget);
    expect(find.text(AppStrings.launchLine), findsOneWidget);
    // Gret rests in the middle when animations are removed.
    final screen = tester.getSize(find.byType(MaterialApp));
    final gret = find.descendant(of: scene, matching: find.byType(GretView));
    expect(tester.getCenter(gret).dx, moreOrLessEquals(screen.width / 2));
    // The app underneath cannot be tapped while the launch screen covers it.
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.pump(AppLaunch.handoff + AppMotion.launch);
    await tester.pump();

    expect(scene, findsNothing);
    expect(find.text(AppStrings.launchLine), findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  testWidgets('does not come back when the student returns from the background', (tester) async {
    await pumpApp(tester, launchScreen: true);
    await tester.pump(AppLaunch.handoff + AppMotion.launch);
    await tester.pump();
    expect(scene, findsNothing);

    hideApp(tester);
    await tester.pump();
    showApp(tester);
    await tester.pumpAndSettle();

    expect(scene, findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  testWidgets('tests and the rest of the app start without it', (tester) async {
    await pumpApp(tester);

    expect(scene, findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  test('the system splash and the launch screen share one navy, so nothing flashes', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final config = pubspec.substring(pubspec.indexOf('\nflutter_native_splash:\n'));
    final colours = [
      for (final match in RegExp(
        r'^\s+color: "#([0-9A-Fa-f]{6})"',
        multiLine: true,
      ).allMatches(config))
        match.group(1)!.toUpperCase(),
    ];
    final navy = AppLaunch.sea.sky.first.toARGB32().toRadixString(16).substring(2).toUpperCase();
    expect(colours, [navy, navy]);
  });

  test('every system splash shows the logo at the size the launch screen starts from', () {
    // Found in review (2026-12-06): older Android and iOS drew a smaller logo (128 dp image, ring
    // 79.5) than Android 12+ (288 dp, ring 132.5), so the logo jumped there at the hand-over. One
    // image for all: at 4x, 1152 px is 288 dp, and its ring is 530 px, 132.5 dp, 82/120 of
    // AppLaunch.systemSplashMark.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final config = pubspec.substring(pubspec.indexOf('\nflutter_native_splash:\n'));
    final images = [
      for (final match in RegExp(r'^\s+image: (\S+)', multiLine: true).allMatches(config))
        match.group(1)!,
    ];
    expect(images, hasLength(2));
    expect(images.toSet(), {'assets/launcher/splash_android12.png'});
    const ring = 530 / 4;
    expect(ring * 120 / 82, moreOrLessEquals(AppLaunch.systemSplashMark, epsilon: 0.5));
  });

  testWidgets('holds still where the system splash left it until the first frame is on screen', (
    tester,
  ) async {
    // Seen on the emulator (2026-12-06): counting from the first frame built, most of the leap
    // played behind the system splash, which stays until that frame is drawn.
    final shown = Completer<void>();
    tester.view.physicalSize = smallPhone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [launchShownProvider.overrideWithValue(shown.future)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LaunchOverlay(child: SizedBox.expand()),
        ),
      ),
    );
    final logo = find.descendant(of: scene, matching: find.byType(DisGretMark));
    final middle = smallPhone.height / 2;

    // Longer than the whole launch, but within the cap.
    await tester.pump(AppLaunch.shownWaitCap - AppLaunch.handoff);
    expect(scene, findsOneWidget, reason: 'nothing runs out behind the system splash');
    expect(tester.getCenter(logo).dy, moreOrLessEquals(middle, epsilon: 2));

    shown.complete();
    await tester.pump();
    await tester.pump(AppLaunch.handoff ~/ 2);
    expect(
      tester.getCenter(logo).dy,
      moreOrLessEquals(middle, epsilon: 2),
      reason: 'a beat in place while the system splash fades out',
    );

    await tester.pump(AppLaunch.handoff);
    await tester.pump(AppMotion.launch ~/ 2);
    expect(tester.getCenter(logo).dy, lessThan(middle - 40), reason: 'then the logo rises');

    await tester.pump(AppMotion.launch);
    await tester.pumpAndSettle();
    expect(scene, findsNothing);
  });

  for (final phone in [smallPhone, const Size(412, 915), const Size(480, 1040)]) {
    testWidgets('on a ${phone.width.toInt()} wide phone the logo starts the size of the system '
        'splash icon, then grows into its place', (tester) async {
      // Seen on the emulator (2026-12-06): the logo shrank by a quarter at the hand-over. Android
      // 12+ draws the splash icon at a fixed size, whatever the width; the board logo follows it.
      tester.view.physicalSize = phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [launchShownProvider.overrideWithValue(Future<void>.value())],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LaunchOverlay(child: SizedBox.expand()),
          ),
        ),
      );
      final logo = find.descendant(of: scene, matching: find.byType(DisGretMark));

      final start = tester.getRect(logo);
      expect(start.width, moreOrLessEquals(AppLaunch.systemSplashMark, epsilon: 0.5));
      expect(start.center, Offset(phone.width / 2, phone.height / 2));

      await tester.pump(AppLaunch.handoff);
      await tester.pump(AppMotion.launch);
      expect(
        tester.getRect(logo).width,
        moreOrLessEquals(AppLaunch.logo * phone.width / AppLaunch.boardWidth, epsilon: 0.5),
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('a phone that never reports the first frame still gets into the app', (tester) async {
    tester.view.physicalSize = smallPhone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [launchShownProvider.overrideWithValue(Completer<void>().future)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LaunchOverlay(child: SizedBox.expand()),
        ),
      ),
    );
    await tester.pump(AppLaunch.shownWaitCap ~/ 2);
    expect(scene, findsOneWidget);

    await tester.pump(AppLaunch.shownWaitCap);
    await tester.pump(AppLaunch.handoff);
    await tester.pump(AppMotion.launch);
    await tester.pumpAndSettle();

    expect(scene, findsNothing);
  });

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    Future<void> pumpLaunch(WidgetTester tester, {VoidCallback? onTap}) async {
      tester.view.physicalSize = smallPhone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [launchShownProvider.overrideWithValue(Future<void>.value())],
          child: MaterialApp(
            theme: theme,
            home: LaunchOverlay(
              child: Scaffold(
                body: Center(
                  child: TextButton(onPressed: onTap, child: const Text('Vào app')),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('$name: the same navy sea as the system splash, in either mode', (tester) async {
      await pumpLaunch(tester);

      final sky = [
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(of: scene, matching: find.byType(DecoratedBox)),
        ))
          if (box.decoration case BoxDecoration(gradient: final LinearGradient sky)) sky,
      ].first;
      expect(sky.colors, AppLaunch.sea.sky);
    });

    testWidgets('$name: the logo rises from the middle, Gret leaps out with a splash, then the '
        'screen dives into the app', (tester) async {
      var taps = 0;
      await pumpLaunch(tester, onTap: () => taps++);

      // The logo starts whole, in the middle, where the system splash leaves it.
      final logo = find.descendant(of: scene, matching: find.byType(DisGretMark));
      expect(tester.getCenter(logo).dy, moreOrLessEquals(smallPhone.height / 2, epsilon: 2));
      expect(tester.widget<DisGretMark>(logo).draw, 1);
      expect(find.byKey(LaunchOverlay.bubblesKey), findsOneWidget);
      expect(find.descendant(of: scene, matching: find.byType(FractionallySizedBox)), findsNothing);

      final gret = find.byType(GretView);
      expect(tester.getCenter(gret).dx, moreOrLessEquals(smallPhone.width / 2));
      final under = tester.getCenter(gret).dy;
      // A beat in place first, while the system splash fades out.
      await tester.pump(AppLaunch.handoff);
      expect(tester.getCenter(gret).dy, under);
      final heights = <double>[];
      var splashed = false;
      for (var step = 0; step < 20; step++) {
        await tester.pump(AppMotion.launch ~/ 20);
        heights.add(tester.getCenter(gret).dy);
        splashed |= find.byKey(LaunchOverlay.splashKey).evaluate().isNotEmpty;
      }
      final rest = heights.last;
      expect(under, greaterThan(rest + 40), reason: 'Gret starts under the water');
      expect(heights.reduce(math.min), lessThan(rest - 10), reason: 'and leaps above its place');
      expect(splashed, isTrue, reason: 'the water splashes as Gret breaks through');
      expect(tester.getCenter(logo).dy, lessThan(smallPhone.height / 2 - 40), reason: 'logo rose');

      // Diving in: the app underneath can be tapped while the screen grows and fades.
      await tester.pump();
      await tester.tap(find.text('Vào app'));
      expect(taps, 1);
      final dive = find.ancestor(of: scene, matching: find.byType(AnimatedScale));
      expect(tester.widget<AnimatedScale>(dive).scale, AppLaunch.diveScale);

      // The fade takes launchFade; settling also proves nothing keeps looping afterwards.
      await tester.pumpAndSettle();
      expect(scene, findsNothing);
      expect(gret, findsNothing);
    });
  }
}
