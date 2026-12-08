// 5.4 Web router (spec 038): five tab routes plus the shop and settings, all inside the shell.
// Tab changes use no transition: they happen many times a day.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/app_providers.dart';
import '../data/web_onboarding.dart';
import '../friends/web_friend_parts.dart';
import '../friends/web_friends_screen.dart';
import '../groups/web_group_new_screen.dart';
import '../groups/web_group_screen.dart';
import '../groups/web_groups_screen.dart';
import '../groups/web_profile_screen.dart';
import '../screens/dizzy_expressions_screen.dart';
import '../screens/web_focus_screen.dart';
import '../screens/web_onboarding_screen.dart';
import '../screens/web_plan_screen.dart';
import '../screens/web_settings_screen.dart';
import '../screens/web_shop_screen.dart';
import '../screens/web_sign_in_screen.dart';
import '../screens/web_sign_up_screen.dart';
import '../screens/web_stats_screen.dart';
import '../screens/web_today_screen.dart';
import '../shell/web_shell.dart';
import '../shell/web_tabs.dart';
import '../web_providers.dart';
import '../widgets/web_page_focus.dart';

Page<void> _page(GoRouterState state, Widget child) => NoTransitionPage<void>(
  key: state.pageKey,
  child: WebPageFocus(child: child),
);

/// Thống kê and Sổ theo dõi are one page with two addresses: the same key keeps the page, and the
/// keyboard on its switch, when moving between them.
Page<void> _statsPage({required bool notebook}) => NoTransitionPage<void>(
  key: const ValueKey('stats'),
  child: WebPageFocus(child: WebStatsScreen(notebook: notebook)),
);

final webRouterProvider = Provider<GoRouter>((ref) {
  // The first run is offered when the app opens at its start address, and only then.
  var opening = true;
  final router = GoRouter(
    navigatorKey: ref.watch(webNavigatorKeyProvider),
    initialLocation: WebRoutes.today,
    redirect: (context, state) {
      final atOpening = opening;
      opening = false;
      if (!atOpening || state.uri.path != WebRoutes.today) return null;
      final done = ref.read(profileRepositoryProvider).isOnboardingDone;
      return done || WebOnboardingRepository().skipped ? null : WebRoutes.welcome;
    },
    routes: [
      // Outside the shell: no navigation to wander off with.
      GoRoute(
        path: WebRoutes.welcome,
        pageBuilder: (c, s) => _page(s, const WebOnboardingScreen()),
      ),
      ShellRoute(
        builder: (context, state, child) => WebShell(
          location: state.uri.toString(),
          // The Thống kê tab opens the section it was left on.
          onGo: (path) => GoRouter.of(context).go(
            path == WebRoutes.stats && ref.read(webStatsMemoryProvider).notebook
                ? WebRoutes.notebook
                : path,
          ),
          child: child,
        ),
        routes: [
          GoRoute(path: WebRoutes.today, pageBuilder: (c, s) => _page(s, const WebTodayScreen())),
          GoRoute(path: WebRoutes.focus, pageBuilder: (c, s) => _page(s, const WebFocusScreen())),
          GoRoute(path: WebRoutes.plan, pageBuilder: (c, s) => _page(s, const WebPlanScreen())),
          GoRoute(path: WebRoutes.stats, pageBuilder: (c, s) => _statsPage(notebook: false)),
          GoRoute(path: WebRoutes.notebook, pageBuilder: (c, s) => _statsPage(notebook: true)),
          GoRoute(
            path: WebRoutes.friends,
            pageBuilder: (c, s) => _page(s, const WebFriendsScreen()),
          ),
          GoRoute(path: WebRoutes.shop, pageBuilder: (c, s) => _page(s, const WebShopScreen())),
          GoRoute(
            path: WebRoutes.dizzy,
            pageBuilder: (c, s) => _page(s, const DizzyExpressionsScreen()),
          ),
          GoRoute(path: WebRoutes.signIn, pageBuilder: (c, s) => _page(s, const WebSignInScreen())),
          GoRoute(path: WebRoutes.signUp, pageBuilder: (c, s) => _page(s, const WebSignUpScreen())),
          GoRoute(path: WebRoutes.groups, pageBuilder: (c, s) => _page(s, const WebGroupsScreen())),
          GoRoute(
            path: WebRoutes.groupNew,
            pageBuilder: (c, s) => _page(s, const WebGroupNewScreen()),
          ),
          GoRoute(
            path: '${WebRoutes.groups}/:gid',
            pageBuilder: (c, s) => _page(s, WebGroupScreen(gid: s.pathParameters['gid']!)),
          ),
          GoRoute(
            path: '${WebRoutes.join}/:token',
            pageBuilder: (c, s) => _page(s, WebJoinScreen(token: s.pathParameters['token']!)),
          ),
          GoRoute(
            path: WebRoutes.profile,
            pageBuilder: (c, s) => _page(s, const WebProfileScreen()),
          ),
          GoRoute(
            path: '${WebRoutes.profile}/:uid',
            pageBuilder: (c, s) => _page(s, WebProfileScreen(uid: s.pathParameters['uid'])),
          ),
          GoRoute(
            path: WebRoutes.settings,
            pageBuilder: (c, s) => _page(s, const WebSettingsScreen()),
          ),
        ],
      ),
    ],
  );
  // A message about what happened on one page does not follow to the next.
  var path = '';
  router.routerDelegate.addListener(() {
    final next = router.routerDelegate.currentConfiguration.uri.path;
    if (next == path) return;
    path = next;
    if (next == WebRoutes.stats || next == WebRoutes.notebook) {
      ref.read(webStatsMemoryProvider).notebook = next == WebRoutes.notebook;
    }
    // The router reports during a build; providers change after it.
    Future.microtask(() {
      if (ref.mounted) ref.read(webFriendsNoticeProvider.notifier).show(null);
    });
  });
  return router;
});
