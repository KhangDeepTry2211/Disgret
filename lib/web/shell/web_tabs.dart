// 5.4 The five tabs of the web shell (spec 038) with their routes, icons and Vietnamese names.
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_strings.dart';

class WebTab {
  const WebTab(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

class WebRoutes {
  WebRoutes._();

  static const String today = '/';
  static const String focus = '/focus';
  static const String plan = '/plan';
  static const String stats = '/stats';
  static const String friends = '/friends';
  static const String shop = '/shop';
  static const String settings = '/settings';
  static const String signIn = '/signin';
  static const String signUp = '/signup';

  /// Design reference of the seven expressions (board WebExpr); no menu links to it.
  static const String dizzy = '/dizzy';

  static const List<WebTab> tabs = [
    WebTab(today, WebStrings.tabToday, Icons.home_outlined),
    WebTab(focus, WebStrings.tabFocus, Icons.timer_outlined),
    WebTab(plan, WebStrings.tabPlan, Icons.calendar_today_outlined),
    WebTab(stats, WebStrings.tabStats, Icons.bar_chart_rounded),
    WebTab(friends, WebStrings.tabFriends, Icons.people_outline_rounded),
  ];

  /// Index of the tab a location belongs to, or -1 for the shop and settings.
  static int indexOf(String location) {
    final path = Uri.parse(location).path;
    for (var i = 0; i < tabs.length; i++) {
      final tab = tabs[i].path;
      if (tab == '/' ? path == '/' : path == tab || path.startsWith('$tab/')) return i;
    }
    return -1;
  }
}
