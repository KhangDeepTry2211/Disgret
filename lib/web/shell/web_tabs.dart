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

  /// Sổ theo dõi, the third section of Thống kê.
  static const String notebook = '/stats/notebook';
  static const String friends = '/friends';
  static const String shop = '/shop';
  static const String settings = '/settings';
  static const String signIn = '/signin';
  static const String signUp = '/signup';
  static const String welcome = '/welcome';
  static const String groups = '/groups';
  static const String groupNew = '/groups/new';
  static const String join = '/join';
  static const String profile = '/profile';

  /// A friend's profile.
  static String person(String uid) => '$profile/$uid';

  static String group(String id) => '$groups/$id';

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
    // Groups and profiles sit with friends (boards WebGroup, WebFriends, WebProfile).
    if (path.startsWith(groups) || path.startsWith(join) || path.startsWith(profile)) {
      return tabs.indexWhere((tab) => tab.path == friends);
    }
    for (var i = 0; i < tabs.length; i++) {
      final tab = tabs[i].path;
      if (tab == '/' ? path == '/' : path == tab || path.startsWith('$tab/')) return i;
    }
    return -1;
  }
}
