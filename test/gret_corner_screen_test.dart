// 5.4 Gret của tôi and Cửa hàng (spec 031): the way in from Hôm nay, the wardrobe, buying with
// enough and too few pearls, one outfit per position, earlier saved data, locked entries and small
// phones. Pearl and unlock rules are those of spec 004.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/gret_corner_catalog.dart';
import 'package:focus_app/data/mascot_species.dart';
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
import 'package:focus_app/providers/gret_corner_providers.dart';
import 'package:focus_app/screens/gret_corner_screen.dart';
import 'package:focus_app/screens/gret_shop_screen.dart';
import 'package:focus_app/screens/today_screen.dart';
import 'package:focus_app/widgets/ui/ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'test_helpers.dart';

const Size _phone = Size(412, 915);

void main() {
  late DateTime now;

  /// Saved sessions worth [pearls] pearls (5 focused minutes each).
  Future<void> earn(int pearls) => SessionRepository().save(
    Session(
      id: 'study',
      habitId: 'h1',
      start: now,
      plannedMinutes: 25,
      focusedSeconds: pearls * 300,
      distractionCount: 2,
    ),
  );

  Future<void> openCorner(WidgetTester tester, {Size size = _phone}) async {
    await pumpApp(tester, size: size, clock: () => now);
    await tapAndSettle(tester, find.byTooltip(AppStrings.cornerOpen));
  }

  /// Scrolls to [finder], then taps it.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, finder);
  }

  Future<void> openShop(WidgetTester tester, {Size size = _phone}) async {
    await openCorner(tester, size: size);
    await tapVisible(tester, find.text(AppStrings.cornerEnterShop));
  }

  Finder item(String id) => find.byKey(ValueKey('corner-item-$id'));
  Finder owned(String id) => find.byKey(ValueKey('wardrobe-item-$id'));
  Finder inside(Finder parent, String text) =>
      find.descendant(of: parent, matching: find.text(text));

  /// The "Mua" button of the open sheet.
  GradientPillButton buyButton(WidgetTester tester, int price) => tester.widget<GradientPillButton>(
    find.widgetWithText(GradientPillButton, AppStrings.cornerObtain(price)),
  );

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));

  int balance(WidgetTester tester) => container(tester).read(pearlBalanceProvider);

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await openMemoryBoxes();
    now = DateTime.now();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    await ProfileRepository().completeOnboarding(
      const UserProfile(motivationTypes: [MotivationType.career], preferredReelLength: 30),
    );
    await GoalRepository().save(const Goal(id: 'g1', title: 'Đỗ đại học', reason: 'Vì tương lai'));
    await HabitRepository().save(
      Habit(id: 'h1', goalId: 'g1', name: 'Ôn Toán', minMinutesPerDay: 30, startDate: now),
    );
  });

  tearDown(() async {
    await Hive.close();
  });

  group('Gret của tôi', () {
    testWidgets('Hôm nay opens it with the pearls, three rows and the shop button', (tester) async {
      await earn(12);
      await openCorner(tester);

      expect(find.byType(GretCornerScreen), findsOneWidget);
      expect(find.text(AppStrings.cornerTitle), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.cornerPearls(12)), findsOneWidget);
      for (final label in [
        AppStrings.cornerRowMascot,
        AppStrings.cornerRowOutfit,
        AppStrings.cornerRowScene,
        AppStrings.cornerNothingWorn,
        AppStrings.cornerEnterShop,
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(inside(find.byKey(const ValueKey('corner-row-mascot')), 'Gret'), findsOneWidget);
      expect(inside(find.byKey(const ValueKey('corner-row-scene')), 'Biển nhà'), findsOneWidget);
    });

    testWidgets('choices saved earlier show as they were, with the same balance', (tester) async {
      await earn(500);
      final repository = GretCornerRepository();
      await repository.saveOwned({'pink_bow', 'coral_scarf', 'sea_kelp', 'mascot_crab'});
      await repository.saveWorn({OutfitSlot.head: 'pink_bow', OutfitSlot.neck: 'coral_scarf'});
      await repository.saveSea(SeaPlace.kelp);
      await repository.saveMascot(MascotSpecies.crab);

      await openCorner(tester);

      expect(inside(find.byKey(const ValueKey('corner-row-mascot')), 'Bơ'), findsOneWidget);
      expect(
        inside(find.byKey(const ValueKey('corner-row-outfit')), 'Nơ hồng, Khăn san hô'),
        findsOneWidget,
      );
      expect(inside(find.byKey(const ValueKey('corner-row-scene')), 'Rừng tảo bẹ'), findsOneWidget);
      // 500 earned − 20 − 30 − 150 − 300.
      expect(balance(tester), 0);
    });

    testWidgets('the rows open the shop on their tab', (tester) async {
      await openCorner(tester);

      await tapVisible(tester, find.byKey(const ValueKey('corner-row-mascot')));
      expect(find.byKey(const ValueKey('corner-mascot-list')), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('Quay lại'));

      await tapVisible(tester, find.byKey(const ValueKey('corner-row-scene')));
      expect(find.byKey(const ValueKey('corner-sea-list')), findsOneWidget);
    });

    testWidgets('the arrows only preview a locked sea', (tester) async {
      await openCorner(tester);

      await tapAndSettle(tester, find.byTooltip(AppStrings.cornerNextSea));

      expect(find.text('Rạn san hô · ${AppStrings.cornerSeaLocked(3)}'), findsOneWidget);
      expect(GretCornerRepository().sea, SeaPlace.home);
    });
  });

  group('Wardrobe', () {
    testWidgets('puts owned items on and takes them off, one per position', (tester) async {
      await earn(100);
      await GretCornerRepository().saveOwned({'pink_bow', 'sailor_hat', 'goggles'});
      await openCorner(tester);
      await tapVisible(tester, find.byKey(const ValueKey('corner-row-outfit')));

      expect(owned('pink_bow'), findsOneWidget);
      expect(owned('life_vest'), findsNothing, reason: 'not owned');

      await tapVisible(tester, owned('pink_bow'));
      await tapVisible(tester, owned('goggles'));
      expect(GretCornerRepository().worn, {
        OutfitSlot.head: 'pink_bow',
        OutfitSlot.eyes: 'goggles',
      });

      await tapVisible(tester, owned('sailor_hat'));
      expect(GretCornerRepository().worn, {
        OutfitSlot.head: 'sailor_hat',
        OutfitSlot.eyes: 'goggles',
      });
      expect(inside(owned('sailor_hat'), AppStrings.cornerWearing), findsOneWidget);
      expect(inside(owned('pink_bow'), AppStrings.cornerOwned), findsOneWidget);

      await tapVisible(tester, owned('goggles'));
      expect(GretCornerRepository().worn, {OutfitSlot.head: 'sailor_hat'});
      expect(balance(tester), 100 - 20 - 40 - 30, reason: 'wearing costs nothing');
    });

    testWidgets('empty: says so and "Mua thêm" opens Tủ đồ', (tester) async {
      await openCorner(tester);
      await tapVisible(tester, find.byKey(const ValueKey('corner-row-outfit')));

      expect(find.text(AppStrings.cornerWardrobeEmpty), findsOneWidget);
      await tapVisible(tester, find.text(AppStrings.cornerShopMore));
      expect(find.byKey(const ValueKey('corner-outfit-list')), findsOneWidget);
    });

    testWidgets('with a friend chosen it says outfits show on Gret only', (tester) async {
      await earn(300);
      await GretCornerRepository().saveOwned({'mascot_crab'});
      await GretCornerRepository().saveMascot(MascotSpecies.crab);
      await openCorner(tester);
      await tapVisible(tester, find.byKey(const ValueKey('corner-row-outfit')));

      expect(find.text(AppStrings.cornerGretOnly), findsOneWidget);
    });
  });

  group('Shop', () {
    testWidgets('four taps from Hôm nay buy and wear the bow', (tester) async {
      await earn(25);
      await pumpApp(tester, size: _phone, clock: () => now);

      await tapAndSettle(tester, find.byTooltip(AppStrings.cornerOpen)); // 1
      await tapAndSettle(tester, find.text(AppStrings.cornerEnterShop)); // 2
      await tapAndSettle(tester, find.text('Nơ hồng')); // 3
      expect(find.text(AppStrings.cornerAfterBuy), findsOneWidget);
      expect(find.text('5'), findsOneWidget, reason: 'pearls left after buying');
      await tapAndSettle(tester, find.text(AppStrings.cornerObtain(20))); // 4

      expect(find.text(AppStrings.cornerGot('Nơ hồng')), findsOneWidget);
      expect(inside(item('pink_bow'), AppStrings.cornerWearing), findsOneWidget);
      expect(GretCornerRepository().owned, {'pink_bow'});
      expect(balance(tester), 5);

      await tapAndSettle(tester, find.byTooltip('Quay lại'));
      await tapAndSettle(tester, find.byTooltip('Quay lại'));
      final look = ProviderScope.containerOf(tester.element(find.byType(TodayScreen)))
          .read(gretLookProvider);
      expect(look.outfit, {OutfitSlot.head: 'assets/mascots/outfits/pink_bow.svg'});
    });

    testWidgets('too few pearls: says how many are missing and cannot buy', (tester) async {
      await earn(25);
      await openShop(tester);

      await tapVisible(tester, item('life_vest'));
      expect(find.text(AppStrings.cornerShort(95)), findsOneWidget);
      expect(find.text(AppStrings.cornerAfterBuy), findsNothing);
      expect(buyButton(tester, 120).onPressed, isNull);

      await tapAndSettle(tester, find.text(AppStrings.cornerObtain(120)));
      expect(GretCornerRepository().owned, isEmpty);
      await tapVisible(tester, find.text(AppStrings.cornerLater));
      expect(balance(tester), 25);
    });

    testWidgets('two quick taps pay once and stay on the shop', (tester) async {
      await earn(100);
      await openShop(tester);
      await tapVisible(tester, item('pink_bow'));

      final buy = find.text(AppStrings.cornerObtain(20));
      await tester.tap(buy);
      await tester.tap(buy, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(GretShopScreen), findsOneWidget);
      expect(GretCornerRepository().owned, {'pink_bow'});
      expect(balance(tester), 80);
    });

    testWidgets('spent more than earned: the balance shows 0, never less', (tester) async {
      await earn(10);
      await GretCornerRepository().saveOwned({'life_vest'});
      await openShop(tester);

      expect(find.bySemanticsLabel(AppStrings.cornerPearls(0)), findsOneWidget);
      await tapVisible(tester, item('pink_bow'));
      expect(find.text(AppStrings.cornerShort(20)), findsOneWidget);
      expect(buyButton(tester, 20).onPressed, isNull);
      expect(balance(tester), 0);
    });

    testWidgets('buying a second hat replaces the first', (tester) async {
      await earn(60);
      await openShop(tester);

      for (final (id, price) in [('pink_bow', 20), ('sailor_hat', 40)]) {
        await tapVisible(tester, item(id));
        await tapVisible(tester, find.text(AppStrings.cornerObtain(price)));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      expect(GretCornerRepository().owned, {'pink_bow', 'sailor_hat'});
      expect(GretCornerRepository().worn, {OutfitSlot.head: 'sailor_hat'});
      expect(balance(tester), 0);
    });

    testWidgets('a tapped outfit is tried on without owning it', (tester) async {
      await openShop(tester);

      await tapVisible(tester, item('goggles'));
      await tapVisible(tester, find.text(AppStrings.cornerLater));
      // The list scrolled down to the card; go back up to the box.
      await tester.drag(find.byKey(const ValueKey('corner-outfit-list')), const Offset(0, 800));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.cornerTrying('Kính bơi')), findsOneWidget);
      expect(GretCornerRepository().owned, isEmpty);
    });

    testWidgets('position chips filter the outfits', (tester) async {
      await openShop(tester);

      await tapVisible(tester, find.byKey(const ValueKey('corner-filter-eyes')));

      expect(item('goggles'), findsOneWidget);
      expect(item('sunglasses'), findsOneWidget);
      expect(item('pink_bow'), findsNothing);
    });

    testWidgets('an item sold later says "Sắp có" and cannot be obtained', (tester) async {
      await earn(500);
      await openShop(tester);

      expect(inside(item('wizard_hat'), AppStrings.cornerSoon), findsOneWidget);
      await tapVisible(tester, item('wizard_hat'));
      expect(find.text(AppStrings.cornerPremium), findsOneWidget);
      expect(find.byType(GradientPillButton), findsNothing);
      expect(find.text(AppStrings.close), findsOneWidget);
    });

    testWidgets('seas: a streak sea says what it needs and is not chosen', (tester) async {
      await openShop(tester);
      await tapAndSettle(tester, find.text(AppStrings.cornerTabSea));

      expect(find.text(AppStrings.cornerStreak(3)), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('corner-sea-ice')));
      expect(find.text(AppStrings.cornerNeedStreak(7)), findsOneWidget);
      expect(GretCornerRepository().sea, SeaPlace.home);
    });

    testWidgets('the crab for 300 pearls swims on Hôm nay instead of Gret', (tester) async {
      await earn(320);
      await openShop(tester);
      await tapAndSettle(tester, find.text(AppStrings.cornerTabMascots));
      await tapVisible(tester, find.text('Bơ'));
      await tapVisible(tester, find.text(AppStrings.cornerObtain(300)));

      expect(GretCornerRepository().mascot, MascotSpecies.crab);
      expect(balance(tester), 20);
    });

    testWidgets('the café look is chosen in the Biển tab', (tester) async {
      await openShop(tester);
      await tapAndSettle(tester, find.text(AppStrings.cornerTabSea));
      final list = find
          .descendant(
            of: find.byKey(const ValueKey('corner-sea-list')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(find.text(AppStrings.cafeDiorama), 200, scrollable: list);
      await tapVisible(tester, find.text(AppStrings.cafeDiorama));

      expect(find.byKey(const ValueKey('corner-cafe-preview-diorama')), findsOneWidget);
    });
  });

  testWidgets('small phone with large text: both screens and the sheets fit', (tester) async {
    await earn(50);
    await GretCornerRepository().saveOwned({'pink_bow'});
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openCorner(tester, size: smallPhone);
    expect(tester.takeException(), isNull);

    await tapVisible(tester, find.byKey(const ValueKey('corner-row-outfit')));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text(AppStrings.cornerShopMore));
    expect(tester.takeException(), isNull);

    await tapVisible(tester, item('life_vest'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text(AppStrings.cornerLater));

    for (final tab in [AppStrings.cornerTabMascots, AppStrings.cornerTabSea]) {
      await tapVisible(tester, find.text(tab));
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}
