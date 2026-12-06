// 6.4 Friend sharing flows on a small phone (spec 034 US1–US7), with fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/friends_rules.dart';
import 'package:focus_app/data/models/friends.dart';
import 'package:focus_app/data/models/habit.dart';
import 'package:focus_app/data/models/milestone.dart';
import 'package:focus_app/data/models/session.dart';
import 'package:focus_app/data/repositories/milestone_repository.dart';
import 'package:focus_app/data/repositories/session_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/providers/account_providers.dart';
import 'package:focus_app/providers/focus_session_provider.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/providers/term_providers.dart';
import 'package:focus_app/router/app_router.dart';
import 'package:focus_app/screens/settings_screen.dart';
import 'package:focus_app/screens/today_screen.dart';
import 'package:focus_app/widgets/gradient_pill_button.dart';
import 'package:focus_app/widgets/ui/floating_nav_bar.dart';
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
  });

  tearDown(() async => Hive.close());

  Finder tab() => find.widgetWithText(NavigationDestination, AppStrings.tabFriends);

  List<String> barLabels(WidgetTester tester) => [
    for (final destination in tester.widgetList<NavigationDestination>(
      find.descendant(
        of: find.byType(FloatingNavBar),
        matching: find.byType(NavigationDestination),
      ),
    ))
      if (destination.label.isNotEmpty) destination.label,
  ];

  Finder settingsOn(Type place) => find.descendant(of: find.byType(place), matching: settingsTab);

  Finder primary(String label) => find.widgetWithText(GradientPillButton, label);

  Future<void> showIn(WidgetTester tester, Finder finder, String list) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(of: find.byKey(ValueKey(list)), matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapIn(WidgetTester tester, Finder finder, String list) async {
    await showIn(tester, finder, list);
    await tapAndSettle(tester, finder);
  }

  Future<void> clearSnackBars(WidgetTester tester) async {
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).clearSnackBars();
    await tester.pumpAndSettle();
  }

  Future<void> saveSession() => SessionRepository().save(
    Session(
      id: 's1',
      habitId: 'h1',
      start: world.now.subtract(const Duration(minutes: 47)),
      end: world.now.subtract(const Duration(minutes: 2)),
      plannedMinutes: 45,
      focusedSeconds: 45 * 60,
      distractionCount: 0,
    ),
  );

  testWidgets('a guest sees no friends tab and its address leads to Hôm nay', (tester) async {
    await world.prepare(guest: true);
    await world.pump(tester);

    expect(tab(), findsNothing);
    await goTo(tester, AppRoutes.friends);
    expect(find.byKey(const ValueKey('friends-consent')), findsNothing);
    expect(find.text(AppStrings.friendsTitle), findsNothing);
    await goTo(tester, AppRoutes.friendsPost);
    expect(find.text(AppStrings.postTitle), findsNothing);
  });

  testWidgets('a guest keeps Cài đặt at the end of the bar, two tabs on each side', (tester) async {
    await world.prepare(guest: true);
    await world.pump(tester);

    expect(barLabels(tester), [
      AppStrings.tabToday,
      AppStrings.tabHabits,
      AppStrings.tabProgress,
      AppStrings.settings,
    ]);
    expect(settingsOn(TodayScreen), findsNothing);
  });

  testWidgets("signed in, Bạn bè takes Cài đặt's place and Cài đặt moves up to the Hôm nay band", (
    tester,
  ) async {
    // Lead's choice (2026-12-06, option A): the bar stays two tabs either side of the hold button.
    await world.prepare();
    await world.pump(tester);

    expect(barLabels(tester), [
      AppStrings.tabToday,
      AppStrings.tabHabits,
      AppStrings.tabProgress,
      AppStrings.tabFriends,
    ]);
    expect(settingsOn(FloatingNavBar), findsNothing);
    expect(settingsOn(TodayScreen), findsOneWidget);
    expect(
      find.descendant(of: settingsOn(TodayScreen), matching: find.byTooltip(AppStrings.settings)),
      findsOneWidget,
    );
    expect(tester.getSize(settingsOn(TodayScreen)).width, greaterThanOrEqualTo(44));

    await tapAndSettle(tester, settingsOn(TodayScreen));
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('consent: under 13 saves nothing', (tester) async {
    await world.prepare();
    await world.pump(tester);

    await tapAndSettle(tester, tab());
    await tapIn(tester, find.text(AppStrings.consentUnder), 'friends-consent');

    expect(find.text(AppStrings.consentUnderMessage), findsOneWidget);
    expect(world.db.consent, isEmpty);
    expect(world.db.profiles, isEmpty);
  });

  testWidgets('consent: the name starts empty, a taken username is refused, then join', (
    tester,
  ) async {
    await world.prepare();
    world.db.addStudent('binh', username: 'binh.hoc');
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    expect(find.text(AppStrings.consentWho), findsOneWidget);
    expect(world.db.consent.keys, ['binh']);
    final name = find.byKey(const ValueKey('friends-share-name'));
    await showIn(tester, name, 'friends-consent');
    expect(tester.widget<TextField>(name).controller!.text, isEmpty);

    await tester.enterText(name, 'Linh');
    final username = find.byKey(const ValueKey('friends-username'));
    await showIn(tester, username, 'friends-consent');
    await tester.enterText(username, 'binh.hoc');
    await tapIn(tester, primary(AppStrings.consentAccept), 'friends-consent');
    expect(find.text(AppStrings.consentTaken), findsOneWidget);
    expect(world.db.consent.keys, ['binh']);

    await tester.drag(find.byKey(const ValueKey('friends-consent')), const Offset(0, 300));
    await tester.pumpAndSettle();
    await showIn(tester, username, 'friends-consent');
    await tester.enterText(username, 'linh.hoc');
    await tapIn(tester, primary(AppStrings.consentAccept), 'friends-consent');

    expect(world.db.profiles[world.me]!.shareName, 'Linh');
    expect(find.text(AppStrings.feedNoFriends), findsOneWidget);
  });

  testWidgets('a request is accepted from the manage screen', (tester) async {
    await world.prepare();
    world.joinMe();
    world.db.addStudent('binh', name: 'Bình');
    world.db.friendships[FriendsRules.pairId(world.me, 'binh')] = Friendship(
      a: 'binh',
      b: world.me,
      from: 'binh',
      createdAt: world.now,
    );
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    await tapAndSettle(tester, find.text(AppStrings.feedWaitingOpen));
    // Report and block are offered on the request itself (constitution I).
    expect(find.byTooltip(AppStrings.personOptions('Bình')), findsOneWidget);
    await tapIn(tester, find.text(AppStrings.accept), 'friends-manage');

    expect(world.db.areFriends(world.me, 'binh'), isTrue);
  });

  testWidgets('adding by an unknown name says not found and suggests nobody', (tester) async {
    await world.prepare();
    world.joinMe();
    world.db.addStudent('binh', name: 'Bình', username: 'binh.hoc');
    await world.pump(tester);
    await goTo(tester, AppRoutes.friendsManage);

    await tester.enterText(find.byKey(const ValueKey('friends-add')), 'binh');
    await tapIn(tester, primary(AppStrings.manageSend), 'friends-manage');

    expect(find.text(AppStrings.addNotFound), findsOneWidget);
    expect(find.text('Bình'), findsNothing);
    expect(world.db.friendships, isEmpty);
  });

  testWidgets('send a photo after a session: app-made label, chosen friends', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.friend('chi', 'Chi');
    await saveSession();
    await world.pump(tester);
    await tapAndSettle(tester, tab());
    await tapAndSettle(tester, find.byTooltip(AppStrings.friendsCamera));

    expect(find.text(AppStrings.labelSession(45)), findsOneWidget);
    expect(tester.widget<GradientPillButton>(primary(AppStrings.postSend)).onPressed, isNull);
    await tapIn(tester, find.text(AppStrings.postPick), 'friends-post');
    await tapIn(tester, find.byKey(const ValueKey('recipient-chi')), 'friends-post');
    await showIn(tester, find.text(AppStrings.postDocumentWarning), 'friends-post');
    await tapAndSettle(tester, primary(AppStrings.postSend));

    final photo = world.db.photos.values.single;
    expect(photo.label, const PhotoLabel.session(45));
    expect(photo.to, ['binh']);
    expect(photo.expiresAt.difference(photo.createdAt), const Duration(hours: 24));
  });

  testWidgets('without a recent session or milestone there is nothing to send', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    await world.pump(tester);
    await goTo(tester, AppRoutes.friendsPost);

    expect(find.text(AppStrings.postNoLabel), findsOneWidget);
    expect(primary(AppStrings.postSend), findsNothing);
  });

  testWidgets('the feed stops at 20 photos with a closing card; old photos are hidden', (
    tester,
  ) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    for (var i = 0; i < 23; i++) {
      world.photoFrom('binh', 'p$i', age: Duration(minutes: i + 1));
    }
    world.photoFrom('binh', 'old', age: const Duration(hours: 25));
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    final feed = await appContainer(tester).read(friendsFeedProvider.future);
    expect(feed.page.photos, hasLength(20));
    expect([for (final photo in feed.page.photos) photo.id], isNot(contains('old')));

    await showIn(tester, find.byKey(const ValueKey('friends-end')), 'friends-feed');
    expect(find.text(AppStrings.feedEnd(20, more: true)), findsOneWidget);
    expect(find.text('Hôm nay bạn bè đăng hơn 20 ảnh'), findsOneWidget);
  });

  testWidgets('react once, change it, and no number is shown', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.photoFrom('binh', 'p1');
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    await tapIn(tester, find.text(AppStrings.reactionFire), 'friends-feed');
    expect(world.db.reactions['p1'], {world.me: ReactionKind.fire});
    await tapIn(tester, find.text(AppStrings.reactionCheer), 'friends-feed');
    expect(world.db.reactions['p1'], {world.me: ReactionKind.cheer});
    expect(find.text('1'), findsNothing);
    await tapIn(tester, find.text(AppStrings.reactionCheer), 'friends-feed');
    expect(world.db.reactions['p1'], isEmpty);
  });

  testWidgets('reporting a photo hides it at once and saves the report', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.photoFrom('binh', 'p1');
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    await tapIn(tester, find.byTooltip(AppStrings.photoOptions), 'friends-feed');
    await tapAndSettle(tester, find.text(AppStrings.report));
    await tapAndSettle(tester, find.text(AppStrings.reportPrivate));
    await tapAndSettle(tester, primary(AppStrings.reportSend));

    final report = world.db.reports.values.single;
    expect(
      (report.target, report.photoId, report.reason),
      ('binh', 'p1', ReportReason.privateInfo),
    );
    expect(find.byKey(const ValueKey('photo-p1')), findsNothing);
    expect(find.text(AppStrings.feedEnd(0, more: false)), findsOneWidget);
  });

  testWidgets('blocking from a photo removes both sides', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.photoFrom('binh', 'p1');
    await world.pump(tester);
    await tapAndSettle(tester, tab());

    await tapIn(tester, find.byTooltip(AppStrings.photoOptions), 'friends-feed');
    await tapAndSettle(tester, find.text(AppStrings.block));
    await tapAndSettle(tester, find.widgetWithText(TextButton, AppStrings.block));

    expect(world.db.isBlocked(world.me, 'binh'), isTrue);
    expect(world.db.friendships, isEmpty);
    expect(find.byKey(const ValueKey('photo-p1')), findsNothing);
    await clearSnackBars(tester);
    await goTo(tester, AppRoutes.friendsManage);
    await showIn(tester, find.text(AppStrings.unblock), 'friends-manage');
    expect(find.text('Bình'), findsOneWidget);
  });

  testWidgets('profiles: my numbers are mine; a friend shows chosen milestones only', (
    tester,
  ) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.db.milestones['binh'] = {
      'm1': PublicMilestone(
        id: 'm1',
        title: 'Chạy 5 km',
        category: MilestoneCategory.health,
        achievedAt: DateTime(2026, 11, 20),
      ),
    };
    await world.pump(tester);
    await goTo(tester, AppRoutes.friendsMe);

    expect(find.text(AppStrings.profileOnlyYou), findsOneWidget);
    expect(find.text(AppStrings.profilePearls), findsOneWidget);

    await goTo(tester, AppRoutes.friendProfile('binh'));
    expect(find.text('Chạy 5 km'), findsOneWidget);
    expect(find.text(AppStrings.profilePearls), findsNothing);
    expect(find.text(AppStrings.profileStreak), findsNothing);

    await goTo(tester, AppRoutes.friendProfile('stranger'));
    expect(find.text(AppStrings.profileGone), findsOneWidget);
  });

  testWidgets('delete one of my photos from the profile', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.photoFrom(world.me, 'mine', to: ['binh']);
    world.db.reactions['mine'] = {'binh': ReactionKind.great};
    await world.pump(tester);
    await goTo(tester, AppRoutes.friendsMe);

    await tapIn(tester, find.byKey(const ValueKey('moment-mine')), 'friends-profile');
    expect(find.text('Bình'), findsOneWidget);
    expect(find.text(AppStrings.reactionGreat), findsOneWidget);
    await tester.ensureVisible(find.text(AppStrings.momentDelete));
    await tapAndSettle(tester, find.text(AppStrings.momentDelete));
    await tapAndSettle(tester, find.widgetWithText(TextButton, AppStrings.momentDelete));

    expect(world.db.photos, isEmpty);
    expect(find.text(AppStrings.profileNoMoments), findsOneWidget);
  });

  testWidgets('ask a friend to confirm today\'s milestone; the answer gives 30 pearls', (
    tester,
  ) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    await MilestoneRepository().save(
      Milestone(
        id: 'm1',
        title: 'Chạy 5 km',
        due: world.now,
        createdAt: DateTime(2026, 11),
        achievedAt: DateTime(2026, 12),
      ),
    );
    await world.pump(tester);
    await goTo(tester, AppRoutes.milestoneDone('m1'));
    expect(appContainer(tester).read(goalPearlsProvider), 10);

    await tapIn(tester, find.text(AppStrings.askConfirm), 'milestone-done-list');
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Bình'));
    expect(world.db.requests.values.single.friend, 'binh');
    await clearSnackBars(tester);
    expect(find.text(AppStrings.askConfirmPending('Bình')), findsOneWidget);
    await showIn(tester, find.text(AppStrings.keepPrivate), 'milestone-done-list');
    expect(primary(AppStrings.showOffMilestone), findsOneWidget);

    world.db.requests['${world.me}_m1'] = world.db.requests.values.single.answered(true, world.now);
    await appContainer(tester).read(friendsActionsProvider).onAppOpen();
    await tester.pumpAndSettle();

    expect(MilestoneRepository().getAll().single.friendConfirmedAt, DateTime(2026, 12));
    expect(appContainer(tester).read(goalPearlsProvider), 30);
  });

  testWidgets('a refused feed asks to check the clock instead of showing "no photos"', (
    tester,
  ) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    // The friendship is gone on the server, as the rules would see a phone with a wrong clock.
    await world.pump(tester);
    await tapAndSettle(tester, tab());
    final stale = await appContainer(tester).read(friendsOverviewProvider.future);
    world.db.friendships.clear();

    final feed = await appContainer(tester).read(friendsServiceProvider)!.feed(stale!);

    expect(feed.allRefused, isTrue);
    expect(feed.page.photos, isEmpty);
  });

  testWidgets('who reacted can be reported or blocked', (tester) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    world.photoFrom(world.me, 'mine', to: ['binh']);
    world.db.reactions['mine'] = {'binh': ReactionKind.fire};
    await world.pump(tester);
    await goTo(tester, AppRoutes.friendsMe);

    await tapIn(tester, find.byKey(const ValueKey('moment-mine')), 'friends-profile');

    expect(find.byTooltip(AppStrings.personOptions('Bình')), findsOneWidget);
  });

  testWidgets('the session summary offers to show it off, with the saved minutes as label', (
    tester,
  ) async {
    await world.prepare();
    world.joinMe();
    world.friend('binh', 'Bình');
    await world.pump(tester);
    final session = appContainer(tester).read(focusSessionProvider.notifier);
    session.start(
      habit: const Habit(id: 'h1', goalId: 'g1', name: 'Ôn bài', minMinutesPerDay: 25),
      minutes: 25,
    );
    await tester.pump();
    world.now = world.now.add(const Duration(minutes: 12));
    session.tick();
    session.finishEarly();
    await tester.pumpAndSettle();

    await tapIn(tester, find.text(AppStrings.showOff), 'summary-list');

    expect(find.text(AppStrings.postTitle), findsOneWidget);
    expect(find.text(AppStrings.labelSession(12)), findsOneWidget);
    expect(SessionRepository().getAll(), hasLength(1));
    expect(world.db.photos, isEmpty);
  });

  testWidgets('signing out hides the tab', (tester) async {
    await world.prepare();
    world.joinMe();
    await world.pump(tester);
    expect(tab(), findsOneWidget);

    expect(settingsOn(FloatingNavBar), findsNothing);

    await appContainer(tester).read(accountActionsProvider).signOut();
    await tester.pumpAndSettle();

    expect(tab(), findsNothing);
    // Cài đặt goes back to the bar's end, so it is never in two places.
    expect(settingsOn(FloatingNavBar), findsOneWidget);
    expect(settingsOn(TodayScreen), findsNothing);
  });
}
