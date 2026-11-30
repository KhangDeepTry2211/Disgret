// 5.3 Widget tests for the round Gret and the eight friends (spec 028).
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/mascot_species.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/mascot/friend_view.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

Future<void> _pump(WidgetTester tester, Widget child, ThemeData theme) async {
  stillAnimations(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

String _drawing(WidgetTester tester) =>
    (tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader as SvgAssetLoader).assetName;

void main() {
  const gretLabels = {
    GretState.happy: 'Gret đang vui',
    GretState.calm: 'Gret đang tập trung, đeo tai nghe',
    GretState.sleep: 'Gret đang ngủ',
    GretState.cheer: 'Gret đang reo mừng',
    GretState.away: 'Gret đang lo lắng',
  };
  const friendLabels = {
    FriendSpecies.octopus: 'Bạn Bạch tuộc',
    FriendSpecies.crab: 'Bạn Cua',
    FriendSpecies.jellyfish: 'Bạn Sứa',
    FriendSpecies.penguin: 'Bạn Chim cánh cụt',
    FriendSpecies.pufferfish: 'Bạn Cá nóc',
    FriendSpecies.seahorse: 'Bạn Cá ngựa',
    FriendSpecies.starfish: 'Bạn Sao biển',
    FriendSpecies.turtle: 'Bạn Rùa',
  };

  test('Five Gret states and eight friends', () {
    expect(GretState.values, hasLength(5));
    expect(FriendSpecies.values, hasLength(8));
  });

  test('Every mascot species maps to its friend drawing; Gret and the whale have none', () {
    for (final species in MascotSpecies.values) {
      final friend = FriendSpecies.of(species);
      if (species == MascotSpecies.gret || species == MascotSpecies.whale) {
        expect(friend, isNull);
      } else {
        expect(friend?.name, species.name);
      }
    }
  });

  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    for (final state in GretState.values) {
      testWidgets('GretView ${state.name} draws its file and is read aloud ($name)', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester, GretView(state: state), theme);

        expect(_drawing(tester), state.asset);
        expect(find.bySemanticsLabel(gretLabels[state]!), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    for (final species in FriendSpecies.values) {
      testWidgets('FriendView ${species.name} draws its file and is read aloud ($name)', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester, FriendView(species: species), theme);

        expect(_drawing(tester), species.asset);
        expect(find.bySemanticsLabel(friendLabels[species]!), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }
  }

  testWidgets('Every drawing is bundled and parses', (tester) async {
    final assets = [
      for (final state in GretState.values) state.asset,
      for (final species in FriendSpecies.values) species.asset,
    ];
    await tester.runAsync(() async {
      for (final asset in assets) {
        await SvgAssetLoader(asset).loadBytes(null);
      }
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('A tappable Gret is a button', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await _pump(tester, GretView(state: GretState.happy, onTap: () => taps++), AppTheme.light);

    await tester.tap(find.byType(GretView));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Gret đang vui')),
      matchesSemantics(label: 'Gret đang vui', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
