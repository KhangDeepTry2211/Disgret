// 5.3 Reference pictures of the one drawing style (spec 030): Gret, the friends and every outfit on
// a light and a dark page, and every sea by day and by night, clear and murky. Windows only, like
// the other goldens (font and anti-aliasing differences elsewhere).
@TestOn('windows')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/mascot_species.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/mascot/friend_view.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/sea/sea_painter.dart';
import 'package:material_ui/material_ui.dart';

import '../test_helpers.dart';

const double _cell = 96;

Future<void> _pumpSheet(WidgetTester tester, Widget child, Size size, ThemeData theme) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  stillAnimations(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  );
  // SVG assets decode asynchronously.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('Gret, friends and outfits, $name', (tester) async {
      final cells = <Widget>[
        for (final state in GretState.values) GretView(state: state, width: _cell, bob: false),
        for (var i = GretState.values.length; i < 10; i++) const SizedBox.square(dimension: _cell),
        for (final asleep in [false, true])
          for (final friend in FriendSpecies.values)
            FriendView(species: friend, width: _cell, asleep: asleep),
        for (final item in GretCornerCatalog.items)
          GretView(
            state: GretState.happy,
            width: _cell,
            bob: false,
            outfit: {item.slot: item.asset},
          ),
        // Everything at once: one item in every position.
        GretView(
          state: GretState.happy,
          width: _cell,
          bob: false,
          outfit: {
            for (final id in ['hero_cape', 'life_vest', 'coral_scarf', 'goggles', 'sailor_hat'])
              GretCornerCatalog.itemById(id)!.slot: GretCornerCatalog.itemById(id)!.asset,
          },
        ),
      ];
      await _pumpSheet(tester, Wrap(children: cells), const Size(_cell * 10, _cell * 5), theme);

      await expectLater(find.byType(Wrap), matchesGoldenFile('world_mascots_$name.png'));
    });
  }

  for (final (name, isNight) in [('day', false), ('night', true)]) {
    testWidgets('every sea by $name, clear and murky', (tester) async {
      const size = Size(180, 280);
      final scenes = [
        for (final clarity in [85.0, 30.0])
          for (final place in SeaPlace.values)
            SizedBox.fromSize(
              size: size,
              child: ClipRect(
                child: CustomPaint(
                  painter: SeaPainter(
                    loop: const AlwaysStoppedAnimation(0.2),
                    clarity: clarity,
                    isNight: isNight,
                    place: place,
                  ),
                ),
              ),
            ),
      ];
      await _pumpSheet(
        tester,
        Wrap(children: scenes),
        Size(size.width * SeaPlace.values.length, size.height * 2),
        AppTheme.light,
      );

      await expectLater(find.byType(Wrap), matchesGoldenFile('world_seas_$name.png'));
    });
  }
}
