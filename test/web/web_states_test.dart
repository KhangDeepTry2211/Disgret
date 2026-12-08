// 5.4 Empty, error and offline states on the web (spec 038 T151): every address opens with no data,
// a lost network is said on every page, and a page that could not be read offers to try again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/repositories/account_repository.dart';
import 'package:focus_app/l10n/app_strings.dart';
import 'package:focus_app/l10n/web_account_strings.dart';
import 'package:focus_app/l10n/web_group_strings.dart';
import 'package:focus_app/l10n/web_strings.dart';
import 'package:focus_app/providers/friends_providers.dart';
import 'package:focus_app/web/away/tab_presence.dart';
import 'package:focus_app/web/router/web_router.dart';
import 'package:focus_app/web/shell/web_network.dart';
import 'package:focus_app/web/shell/web_tabs.dart';
import 'package:focus_app/web/web_app.dart';
import 'package:focus_app/web/widgets/web_button.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes/account_overrides.dart';
import '../fakes/fake_auth_service.dart';
import '../fakes/fake_friends_store.dart';
import '../fakes/fake_groups_store.dart';
import '../fakes/in_memory_remote_store.dart';
import '../test_helpers.dart';
import 'web_test_helpers.dart';

class _Network implements WebNetwork {
  _Network(this.online);

  @override
  bool online;

  void Function(bool)? _changed;

  void set(bool value) {
    online = value;
    _changed?.call(value);
  }

  @override
  void watch(void Function(bool online) onChange) => _changed = onChange;

  @override
  void dispose() {}
}

/// Every address of the web app.
final _routes = [
  WebRoutes.today,
  WebRoutes.focus,
  WebRoutes.plan,
  WebRoutes.stats,
  WebRoutes.notebook,
  WebRoutes.friends,
  WebRoutes.shop,
  WebRoutes.settings,
  WebRoutes.signIn,
  WebRoutes.signUp,
  WebRoutes.groups,
  WebRoutes.groupNew,
  WebRoutes.group('khong-co'),
  '${WebRoutes.join}/hong',
  WebRoutes.profile,
  WebRoutes.person('khong-co'),
  WebRoutes.dizzy,
];

void main() {
  late FakeAuthService auth;
  late FakeFriendsBackend friends;
  late FakeGroupsBackend groups;

  setUp(() async {
    await openMemoryBoxes();
    auth = FakeAuthService();
    friends = FakeFriendsBackend();
    groups = FakeGroupsBackend();
  });
  tearDown(() async => Hive.close());

  Future<void> signIn() async {
    final user = await auth.signUp('an@example.com', 'matkhau123');
    await AccountRepository().setOwner(user.uid, user.email);
    friends.addStudent('uid1', name: 'An', username: 'an.hoc', code: 'AAAA2222');
  }

  Future<ProviderContainer> open(WidgetTester tester, {_Network? network, Size? size}) async {
    await pumpWeb(
      tester,
      size: size ?? desktop,
      overrides: [
        ...accountOverrides(auth, InMemoryRemoteStore(), friends: friends, groups: groups),
        tabPresenceProvider.overrideWithValue(FakeTab()),
        friendsRetryWaitsProvider.overrideWithValue(const []),
        if (network != null) webNetworkProvider.overrideWithValue(network),
      ],
    );
    return ProviderScope.containerOf(tester.element(find.byType(DisGretWebApp)));
  }

  Future<void> go(WidgetTester tester, ProviderContainer container, String route) async {
    container.read(webRouterProvider).go(route);
    await tester.pumpAndSettle();
  }

  for (final signedIn in [false, true]) {
    for (final size in [desktop, const Size(390, 800)]) {
      testWidgets('every page opens with no data, signed in $signedIn, ${size.width}', (
        tester,
      ) async {
        if (signedIn) await signIn();
        final container = await open(tester, size: size);
        for (final route in _routes) {
          await go(tester, container, route);
          expect(tester.takeException(), isNull, reason: route);
        }
      });
    }
  }

  testWidgets('with reduced motion nothing moves on any page', (tester) async {
    await signIn();
    final container = await open(tester);
    for (final route in _routes) {
      await go(tester, container, route);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.transientCallbackCount, 0, reason: route);
      // Opening the next page from here starts no animation either.
      expect(tester.binding.hasScheduledFrame, isFalse, reason: route);
    }
  });

  testWidgets('a lost network is said on every page, and not after it comes back', (tester) async {
    final network = _Network(false);
    final container = await open(tester, network: network);
    for (final route in _routes) {
      await go(tester, container, route);
      expect(find.text(WebStrings.offline), findsOneWidget, reason: route);
    }
    network.set(true);
    await tester.pumpAndSettle();
    expect(find.text(WebStrings.offline), findsNothing);
    network.set(false);
    await tester.pumpAndSettle();
    expect(find.text(WebStrings.offline), findsOneWidget);
  });

  testWidgets('pages that need the server say they could not read it and try again', (
    tester,
  ) async {
    await signIn();
    final container = await open(tester);
    await go(tester, container, WebRoutes.today);
    friends.offline = true;
    groups.offline = true;
    for (final route in [
      WebRoutes.friends,
      WebRoutes.groups,
      WebRoutes.group('g1'),
      WebRoutes.profile,
      WebRoutes.person('uid2'),
    ]) {
      await go(tester, container, route);
      expect(find.textContaining(AppStrings.friendsFailed), findsWidgets, reason: route);
      expect(find.widgetWithText(WebButton, WebAccount.retry), findsWidgets, reason: route);
    }
    friends.offline = false;
    groups.offline = false;
    await go(tester, container, WebRoutes.groups);
    final retry = find.widgetWithText(WebButton, WebAccount.retry);
    if (retry.evaluate().isNotEmpty) {
      await tester.tap(retry.first);
      await tester.pumpAndSettle();
    }
    expect(find.text(WebGroups.none), findsOneWidget);
  });
}
