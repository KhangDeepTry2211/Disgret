// 5.4 Saved choices made before the one art style (spec 030, US2): written the way the old version
// stored them, they are all still recognised and drawn, and the pearl balance does not move.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/mascot_species.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/data/sea_cafe.dart';
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/widgets/mascot/friend_view.dart';
import 'package:hive/hive.dart';

import 'test_helpers.dart';

void main() {
  setUp(openMemoryBoxes);
  tearDown(() async => Hive.close());

  final everyId = [
    for (final item in GretCornerCatalog.items) item.id,
    for (final mascot in GretCornerCatalog.mascots) mascot.id,
    for (final sea in GretCornerCatalog.seas) sea.id,
    for (final decoration in GretCornerCatalog.decorations) decoration.id,
  ];

  Future<void> storeOldChoices({required String mascot}) async {
    final profile = Hive.box<dynamic>('profile');
    await profile.put('corner_owned', everyId);
    await profile.put('corner_worn', {
      for (final item in GretCornerCatalog.items) item.slot.name: item.id,
    });
    await profile.put('corner_sea', 'volcano');
    await profile.put('corner_mascot', mascot);
    await profile.put('corner_mascot_style', 'flat');
    await profile.put('corner_decor', {
      for (final decoration in GretCornerCatalog.decorations) decoration.spot.name: decoration.id,
    });
    await profile.put('corner_cafe_look', 'diorama');
  }

  test('every owned, worn, chosen and placed thing is still there and has a drawing', () async {
    await storeOldChoices(mascot: 'gret');
    await SessionRepository().save(
      Session(
        id: 's',
        habitId: 'h',
        start: DateTime(2026, 11, 1),
        plannedMinutes: 25,
        focusedSeconds: 100000 * 300,
        distractionCount: 0,
      ),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = container.read(gretCornerProvider);
    final look = container.read(gretLookProvider);

    expect(state.owned, everyId.toSet());
    expect(state.sea.name, 'volcano');
    expect(state.cafeLook, CafeLook.diorama);
    expect(look.outfit.keys.toSet(), {for (final item in GretCornerCatalog.items) item.slot});
    expect(look.decor, hasLength(state.decor.length));
    expect(state.decor, isNotEmpty);
    for (final asset in [...look.outfit.values, ...look.decor.values]) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
    expect(container.read(pearlBalanceProvider), 100000 - state.spent);
    expect(Hive.box<dynamic>('profile').get('corner_mascot_style'), 'flat');
  });

  for (final species in MascotSpecies.values) {
    test('a chosen ${species.name} is still the chosen mascot, in the new drawing', () async {
      await storeOldChoices(mascot: species.name);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final look = container.read(gretLookProvider);

      expect(look.species, species);
      final friend = FriendSpecies.of(species);
      if (friend == null) {
        expect(look.outfit, isNotEmpty);
      } else {
        expect(look.outfit, isEmpty, reason: 'Only Gret wears outfits');
        expect(File(friend.asset()).existsSync(), isTrue);
        expect(File(friend.asset(asleep: true)).existsSync(), isTrue);
      }
    });
  }
}
