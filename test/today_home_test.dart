// Hôm nay, Gret's home on the sea floor (lead's choice, 2026-12-05: "A: Nhà của Gret"): sand
// along the sheet's curve and the two rock ledges with the shell house and the decorations placed
// in Góc của Gret, under the water and clear of Gret. Tapping the home opens Góc của Gret.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/models/goal.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/motivation_type.dart';
import 'package:focus_app/data/models/user_profile.dart';
import 'package:focus_app/data/repositories/goal_repository.dart';
import 'package:focus_app/data/repositories/gret_corner_repository.dart';
import 'package:focus_app/data/repositories/habit_repository.dart';
import 'package:focus_app/data/repositories/profile_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/screens/gret_corner_screen.dart';
import 'package:focus_app/theme/app_theme.dart';
import 'package:focus_app/widgets/mascot/gret_view.dart';
import 'package:focus_app/widgets/sea/gret_home.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

final Finder _left = find.byKey(const ValueKey('today-home-left'));
final Finder _house = find.byKey(const ValueKey('today-home-house'));

void main() {
  late DateTime now;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    final today = DateTime.now();
    now = DateTime(today.year, today.month, today.day, 10);
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  });

  tearDown(() async {
    await Hive.close();
  });

  Future<void> openApp(WidgetTester tester) => pumpApp(tester, size: _phone, clock: () => now);

  /// Both ledges show, stand under the water (below Gret's middle, where the waves are), cover
  /// neither Gret nor its line and rest on the sheet's curve, at the two sides.
  void expectHomeOnTheFloor(WidgetTester tester) {
    expect(find.byType(GretHomeLedge), findsNWidgets(2));
    final gret = tester.getRect(find.byType(GretView));
    final sheet = tester.getRect(find.byKey(const ValueKey('today-sheet')));
    final curve = AppNight.sheetCurve * _phone.width / AppNight.width;
    final line = find.byKey(const ValueKey('today-gret-bubble'));
    for (final ledge in [_left, _house]) {
      final rect = tester.getRect(ledge);
      expect(rect.overlaps(gret), isFalse);
      if (line.evaluate().isNotEmpty) expect(rect.overlaps(tester.getRect(line)), isFalse);
      expect(rect.top, greaterThan(gret.center.dy));
      expect(rect.bottom, lessThanOrEqualTo(sheet.top + curve));
    }
    expect(tester.getRect(_left).left, lessThan(_phone.width / 4));
    expect(tester.getRect(_house).right, greaterThan(_phone.width * 3 / 4));
  }

  testWidgets("Gret's home stands on the sea floor, under the water and clear of Gret", (
    tester,
  ) async {
    await openApp(tester);

    expectHomeOnTheFloor(tester);
  });

  testWidgets('with many habits the sea is short, and the home still fits under the water', (
    tester,
  ) async {
    for (var i = 2; i <= 6; i++) {
      await HabitRepository().save(
        Habit(id: 'h$i', goalId: 'g1', name: 'Thói quen $i', minMinutesPerDay: 10, startDate: now),
      );
    }
    await openApp(tester);

    expectHomeOnTheFloor(tester);
  });

  testWidgets('with system text ×2 Gret sinks, and the home still fits under the water', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openApp(tester);

    expectHomeOnTheFloor(tester);
  });

  testWidgets('a decoration placed in Góc của Gret stands by the house', (tester) async {
    final chest = GretCornerCatalog.decorations.firstWhere(
      (decoration) => decoration.spot == DecorSpot.byHouse,
    );
    await GretCornerRepository().saveDecor({DecorSpot.byHouse: chest.id});
    await openApp(tester);

    final drawings = tester
        .widgetList<SvgPicture>(find.descendant(of: _house, matching: find.byType(SvgPicture)))
        .map((picture) => picture.bytesLoader)
        .whereType<SvgAssetLoader>()
        .map((loader) => loader.assetName);
    expect(drawings, contains(chest.asset));
  });

  testWidgets('empty spots stay bare rock on Hôm nay: no dashed rings', (tester) async {
    await openApp(tester);

    final drawings = tester
        .widgetList<SvgPicture>(
          find.descendant(of: find.byType(GretHomeLedge), matching: find.byType(SvgPicture)),
        )
        .map((picture) => picture.bytesLoader)
        .whereType<SvgAssetLoader>()
        .map((loader) => loader.assetName);
    expect(drawings, isNot(contains(GretHomeLedge.emptySpotAsset)));
  });

  for (final (name, ledge) in [('house', _house), ('left ledge', _left)]) {
    testWidgets('tapping the $name opens Góc của Gret', (tester) async {
      await openApp(tester);

      await tester.tap(ledge);
      await tester.pumpAndSettle();

      expect(find.byType(GretCornerScreen), findsOneWidget);
    });
  }

  testWidgets('a screen reader finds the home once, as a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester);

    final home = find.bySemanticsLabel(AppStrings.todayHome);
    expect(home, findsOneWidget);
    expect(tester.getSemantics(home), isSemantics(isButton: true, hasTapAction: true));
    semantics.dispose();
  });
}
