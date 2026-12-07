// 3.2 What a web page can know and do about its own tab (spec 038 FR-020, FR-021): whether it is
// shown, its title and icon, and one browser notification. It never sees other tabs. The browser
// version is chosen at compile time; tests use a fake.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tab_presence_stub.dart' if (dart.library.js_interop) 'tab_presence_web.dart';

/// [ask]: the browser has not been asked yet.
enum NotifyPermission { unsupported, ask, granted, denied }

abstract class TabPresence {
  /// Called with false when the tab is hidden and true when it is shown again.
  void watch(void Function(bool visible) onChange);

  /// Changes the tab's title and icon to say Dizzy is waiting.
  void showAway(String title);

  /// Puts the title and icon back.
  void showHere();

  NotifyPermission get notifyPermission;

  /// Opens the browser's own question. Call it only from a press the student made.
  Future<NotifyPermission> requestNotifyPermission();

  void notify(String title, String body);

  void closeNotification();

  void dispose();
}

final tabPresenceProvider = Provider<TabPresence>((ref) {
  final presence = createTabPresence();
  ref.onDispose(presence.dispose);
  return presence;
});
