// 5.4 Web router (spec 038): five tab routes plus the shop and settings, all inside the shell.
// Tab changes use no transition: they happen many times a day.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../screens/dizzy_expressions_screen.dart';
import '../screens/web_focus_screen.dart';
import '../screens/web_placeholder_screen.dart';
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

Page<void> _page(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

final webRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: ref.watch(webNavigatorKeyProvider),
    initialLocation: WebRoutes.today,
    routes: [
      ShellRoute(
        builder: (context, state, child) => WebShell(
          location: state.uri.toString(),
          onGo: (path) => GoRouter.of(context).go(path),
          child: child,
        ),
        routes: [
          GoRoute(path: WebRoutes.today, pageBuilder: (c, s) => _page(s, const WebTodayScreen())),
          GoRoute(path: WebRoutes.focus, pageBuilder: (c, s) => _page(s, const WebFocusScreen())),
          GoRoute(path: WebRoutes.plan, pageBuilder: (c, s) => _page(s, const WebPlanScreen())),
          GoRoute(path: WebRoutes.stats, pageBuilder: (c, s) => _page(s, const WebStatsScreen())),
          GoRoute(
            path: WebRoutes.friends,
            pageBuilder: (c, s) =>
                _page(s, const WebPlaceholderScreen(title: WebStrings.tabFriends)),
          ),
          GoRoute(path: WebRoutes.shop, pageBuilder: (c, s) => _page(s, const WebShopScreen())),
          GoRoute(
            path: WebRoutes.dizzy,
            pageBuilder: (c, s) => _page(s, const DizzyExpressionsScreen()),
          ),
          GoRoute(path: WebRoutes.signIn, pageBuilder: (c, s) => _page(s, const WebSignInScreen())),
          GoRoute(path: WebRoutes.signUp, pageBuilder: (c, s) => _page(s, const WebSignUpScreen())),
          GoRoute(
            path: WebRoutes.settings,
            pageBuilder: (c, s) => _page(s, const WebSettingsScreen()),
          ),
        ],
      ),
    ],
  );
});
