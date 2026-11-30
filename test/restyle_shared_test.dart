// 5.1, 5.3 Spec 027 shared pieces: the round Gret from SVG and the night band, light and dark.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/mascot_mood.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Brightness brightness,
  bool still = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: app!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  test('every mood maps to one of the five drawn Gret states', () {
    expect(GretState.of(MascotMood.happy), GretState.happy);
    expect(GretState.of(MascotMood.neutral), GretState.happy);
    expect(GretState.of(MascotMood.proud), GretState.cheer);
    expect(GretState.of(MascotMood.celebrating), GretState.cheer);
    expect(GretState.of(MascotMood.focused), GretState.calm);
    expect(GretState.of(MascotMood.sleeping), GretState.sleep);
    expect(GretState.of(MascotMood.sad), GretState.away);
    for (final mood in MascotMood.values) {
      expect(GretState.of(mood).asset, startsWith('assets/mascots/gret/gret-'));
    }
    expect(GretState.calm.asset, 'assets/mascots/gret/gret-calm-headphones.svg');
  });

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      testWidgets('the night band holds Gret, reads "Gret đang vui" and drifts', (tester) async {
        final semantics = tester.ensureSemantics();
        var taps = 0;
        await _pump(
          tester,
          NightBand(
            gret: GretView(state: GretState.happy, onTap: () => taps++),
          ),
          brightness: brightness,
        );
        expect(tester.getSize(find.byType(NightBand)), const Size(390, AppNight.height));
        final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
        expect((picture.bytesLoader as SvgAssetLoader).assetName, GretState.happy.asset);
        expect(find.bySemanticsLabel(AppStrings.gretMood(AppStrings.moodHappy)), findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);
        await tester.tap(find.byType(GretView));
        expect(taps, 1);
        semantics.dispose();
      });

      testWidgets('with animations removed, nothing moves', (tester) async {
        await _pump(
          tester,
          const NightBand(gret: GretView(state: GretState.sleep)),
          brightness: brightness,
          still: true,
        );
        expect(tester.hasRunningAnimations, isFalse);
        expect(find.byKey(const ValueKey('gret-sleep')), findsOneWidget);
      });
    });
  }

  test('the band uses the board colours of each mode', () {
    expect(AppNight.light.sky, const Color(0xFF0A2A6B));
    expect(AppNight.dark.sky, const Color(0xFF06122B));
  });
}
