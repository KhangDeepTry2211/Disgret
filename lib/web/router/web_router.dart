// 5.4 Web router (spec 038): five tab routes plus the shop and settings, all inside the shell.
// Tab changes use no transition: they happen many times a day.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';
import '../screens/dizzy_expressions_screen.dart';
import '../screens/web_placeholder_screen.dart';
import '../shell/web_shell.dart';
import '../shell/web_tabs.dart';

Page<void> _page(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

final webRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: WebRoutes.today,
    routes: [
      ShellRoute(
        builder: (context, state, child) => WebShell(
          location: state.uri.toString(),
          onGo: (path) => GoRouter.of(context).go(path),
          child: child,
        ),
        routes: [
          GoRoute(
            path: WebRoutes.today,
            pageBuilder: (c, s) => _page(s, const WebPlaceholderScreen(title: WebStrings.tabToday)),
          ),
          GoRoute(
            path: WebRoutes.focus,
            pageBuilder: (c, s) => _page(s, const WebPlaceholderScreen(title: WebStrings.tabFocus)),
          ),
          GoRoute(
            path: WebRoutes.plan,
            pageBuilder: (c, s) => _page(s, const WebPlaceholderScreen(title: WebStrings.tabPlan)),
          ),
          GoRoute(
            path: WebRoutes.stats,
            pageBuilder: (c, s) => _page(s, const WebPlaceholderScreen(title: WebStrings.tabStats)),
          ),
          GoRoute(
            path: WebRoutes.friends,
            pageBuilder: (c, s) =>
                _page(s, const WebPlaceholderScreen(title: WebStrings.tabFriends)),
          ),
          GoRoute(
            path: WebRoutes.shop,
            pageBuilder: (c, s) =>
                _page(s, const WebPlaceholderScreen(title: WebStrings.shopTitle)),
          ),
          GoRoute(
            path: WebRoutes.dizzy,
            pageBuilder: (c, s) => _page(s, const DizzyExpressionsScreen()),
          ),
          GoRoute(
            path: WebRoutes.settings,
            pageBuilder: (c, s) =>
                _page(s, const WebPlaceholderScreen(title: WebStrings.settingsTitle)),
          ),
        ],
      ),
    ],
  );
});
