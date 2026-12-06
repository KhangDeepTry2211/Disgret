// Bạn bè as "Rạn san hô của nhóm", phase 1 (lead, 2026-12-06;
// docs/superpowers/specs/2026-12-06-friends-reef-design.md): the sea band of mascots, full-bleed
// photo cards with double tap to cheer, and a closing card that leads back to Hôm nay.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/mascot_mood.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/friends/friend_profile_screen.dart';
import 'package:focus_app/screens/today_screen.dart';
import 'package:focus_app/widgets/friends/reef_band.dart';
import 'package:focus_app/widgets/mascot/companion_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'fakes/friends_world.dart';
import 'test_helpers.dart';

void main() {
  late FriendsWorld world;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() async {
    await openMemoryBoxes();
    VideoPlayerPlatform.instance = FakeVideoPlayerPlatform();
    world = FriendsWorld(DateTime(2026, 12, 1, 15));
    await world.prepare();
    world.joinMe();
  });

  tearDown(() async => Hive.close());

  Future<void> openFeed(WidgetTester tester) async {
    await world.pump(tester);
    await goTo(tester, AppRoutes.friends);
  }

  Finder frame(String id) => find.byKey(ValueKey('photo-frame-$id'));

  Future<void> doubleTap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(finder);
    await tester.pump();
  }

  group('sea band', () {
    testWidgets('friends with a photo come first, awake with a ring; the others sleep', (
      tester,
    ) async {
      world.friend('minh', 'Minh');
      world.friend('vy', 'Vy');
      world.friend('khoa', 'Khoa');
      world.photoFrom('vy', 'p1');
      await openFeed(tester);

      final band = find.byType(ReefBand);
      expect(band, findsOneWidget);
      final names = [
        for (final text in tester.widgetList<Text>(
          find.descendant(of: band, matching: find.byKey(const ValueKey('reef-name'))),
        ))
          text.data,
      ];
      expect(names, [AppStrings.friendsMe, 'Vy', 'Minh', 'Khoa']);

      expect(find.bySemanticsLabel(AppStrings.reefMate('Vy', news: true)), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.reefMate('Minh', news: false)), findsOneWidget);

      MascotMood moodOf(String uid) => tester
          .widget<CompanionView>(
            find.descendant(
              of: find.byKey(ValueKey('reef-mate-$uid')),
              matching: find.byType(CompanionView),
            ),
          )
          .mood;
      expect(moodOf('vy'), MascotMood.happy);
      expect(moodOf('minh'), MascotMood.sleeping);
      expect(moodOf('khoa'), MascotMood.sleeping);
      expect(find.byKey(const ValueKey('reef-ring-vy')), findsOneWidget);
      expect(find.byKey(const ValueKey('reef-ring-minh')), findsNothing);
    });

    testWidgets('a friend opens their profile from the band', (tester) async {
      world.friend('minh', 'Minh');
      world.photoFrom('minh', 'p1');
      await openFeed(tester);

      await tapAndSettle(tester, find.byKey(const ValueKey('reef-mate-minh')));

      expect(find.byType(FriendProfileScreen), findsOneWidget);
    });
  });

  group('photo card', () {
    setUp(() {
      world.friend('minh', 'Minh');
      world.photoFrom('minh', 'p1', caption: 'Xong chương 3 rồi!');
    });

    testWidgets('the words and the reactions sit on the photo', (tester) async {
      await openFeed(tester);

      final size = tester.getSize(frame('p1'));
      expect(size.width / size.height, moreOrLessEquals(4 / 5, epsilon: 0.01));
      for (final text in ['Xong chương 3 rồi!', AppStrings.reactionCheer]) {
        expect(find.descendant(of: frame('p1'), matching: find.text(text)), findsOneWidget);
      }
    });

    testWidgets("the poster's name opens their profile", (tester) async {
      await openFeed(tester);

      final poster = find.bySemanticsLabel(AppStrings.friendsOpenProfile('Minh'));
      expect(poster, findsWidgets);
      await tapAndSettle(
        tester,
        find.descendant(of: frame('p1'), matching: find.byKey(const ValueKey('photo-poster'))),
      );

      expect(find.byType(FriendProfileScreen), findsOneWidget);
    });

    testWidgets('a double tap cheers once and never takes it away', (tester) async {
      await openFeed(tester);

      await doubleTap(tester, frame('p1'));
      await tester.pumpAndSettle();
      expect(world.db.reactions['p1']?[world.me], ReactionKind.cheer);

      await doubleTap(tester, frame('p1'));
      await tester.pumpAndSettle();
      expect(world.db.reactions['p1']?[world.me], ReactionKind.cheer);
    });

    testWidgets('a double tap bursts bubbles, none when animations are removed', (tester) async {
      await openFeed(tester);

      await doubleTap(tester, frame('p1'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bubble-burst')), findsNothing);

      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
      await tester.pump();
      await doubleTap(tester, frame('p1'));
      expect(find.byKey(const ValueKey('bubble-burst')), findsOneWidget);
      // Let the burst finish before the test ends (the looping mascots never settle).
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('bubble-burst')), findsNothing);
    });

    testWidgets('with large text the caption and the reactions go under the photo', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openFeed(tester);

      for (final text in ['Xong chương 3 rồi!', AppStrings.reactionCheer]) {
        expect(find.text(text), findsOneWidget);
        expect(find.descendant(of: frame('p1'), matching: find.text(text)), findsNothing);
      }
    });
  });

  testWidgets('the closing card leads back to Hôm nay', (tester) async {
    world.friend('minh', 'Minh');
    world.photoFrom('minh', 'p1');
    await openFeed(tester);

    await tester.scrollUntilVisible(
      find.text(AppStrings.feedBackToStudy),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('friends-feed')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapAndSettle(tester, find.text(AppStrings.feedBackToStudy));

    expect(find.byType(TodayScreen), findsOneWidget);
    expect(
      appContainer(tester).read(routerProvider).routerDelegate.currentConfiguration.uri.path,
      AppRoutes.today,
    );
  });
}
