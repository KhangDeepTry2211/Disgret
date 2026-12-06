// 5.3 Reusable Gret and sea widgets (spec 003 FR-007, FR-015, FR-018, FR-020).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/mascot_mood.dart';
import 'package:focus_app/widgets/mascot/companion_view.dart';
import 'package:focus_app/widgets/mascot/friend_view.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/widgets/mascot/mascot_look.dart';
import 'package:focus_app/widgets/sea/clarity_card.dart';
import 'package:focus_app/widgets/sea/sea_scene.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  group('One drawing style (spec 030)', () {
    test('an outfit is layered on Gret: cape behind, then body, neck, eyes, head', () {
      final layers = GretView.layers(GretState.happy, {
        for (final slot in OutfitSlot.values.reversed) slot: slot.name,
      });

      expect(layers, ['back', GretState.happy.asset, 'body', 'neck', 'eyes', 'head']);
    });

    test('every catalog outfit, Gret state and friend pose has its drawing', () {
      final assets = [
        for (final item in GretCornerCatalog.items) item.asset,
        for (final state in GretState.values) state.asset,
        for (final friend in FriendSpecies.values)
          for (final asleep in [false, true]) friend.asset(asleep: asleep),
      ];
      for (final asset in assets) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    });

    test('every species is drawn: Gret round, the crab as a hermit crab', () {
      for (final species in MascotSpecies.values) {
        expect(FriendSpecies.of(species) == null, species == MascotSpecies.gret);
      }
      expect(FriendSpecies.of(MascotSpecies.crab), FriendSpecies.hermit);
      expect(FriendSpecies.of(MascotSpecies.whale), FriendSpecies.whale);
    });

    test('every mood has its words', () {
      for (final mood in MascotMood.values) {
        expect(MascotLook.lines(mood), isNotEmpty);
        expect(MascotLook.moodLabel(mood), isNotEmpty);
      }
    });

    testWidgets('a friend sleeps with closed eyes and wears nothing', (tester) async {
      await pumpStandalone(
        tester,
        const Scaffold(
          body: CompanionView(
            mood: MascotMood.sleeping,
            species: MascotSpecies.seahorse,
            outfit: {OutfitSlot.head: 'assets/mascots/outfits/sailor_hat.svg'},
          ),
        ),
      );

      expect(find.byKey(const ValueKey('friend-seahorse-sleep')), findsOneWidget);
      expect(find.byType(SvgPicture), findsOneWidget, reason: 'Only Gret wears outfits');
    });

    testWidgets('Gret wears the outfit on the same canvas', (tester) async {
      await pumpStandalone(
        tester,
        const Scaffold(
          body: CompanionView(
            mood: MascotMood.focused,
            outfit: {OutfitSlot.eyes: 'assets/mascots/outfits/goggles.svg'},
          ),
        ),
      );

      expect(find.byKey(const ValueKey('gret-calm')), findsOneWidget);
      expect(find.byType(SvgPicture), findsNWidgets(2));
    });
  });

  test('clarity labels follow the thresholds', () {
    expect(ClarityCard.labelFor(90), AppStrings.clarityClear);
    expect(ClarityCard.labelFor(50), AppStrings.clarityHazy);
    expect(ClarityCard.labelFor(10), AppStrings.clarityMurky);
  });

  testWidgets('the sea describes Gret and the clarity to screen readers', (tester) async {
    await pumpStandalone(tester, const Scaffold(body: SeaScene(clarity: 32, mood: MascotMood.sad)));

    expect(find.bySemanticsLabel('Gret đang buồn. Biển trong 32%.'), findsOneWidget);
  });

  testWidgets('with "remove animations" on, nothing keeps animating', (tester) async {
    await pumpStandalone(
      tester,
      const Scaffold(
        body: Column(
          children: [
            SeaScene(clarity: 85, mood: MascotMood.happy),
            ClarityCard(clarity: 85),
          ],
        ),
      ),
    );

    // pumpStandalone settled already; a looping controller would keep scheduling frames.
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('85%'), findsOneWidget);
  });

  testWidgets('with animations on, the sea keeps moving', (tester) async {
    await pumpStandalone(tester, const Scaffold(body: SizedBox()));
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SeaScene(clarity: 85, mood: MascotMood.happy)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.binding.hasScheduledFrame, isTrue);
    // Remove the looping scene before the test ends.
    await tester.pumpWidget(const SizedBox());
  });
}
