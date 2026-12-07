// 3.2 What a web page can know and do about its own tab (spec 038 FR-020, FR-021): whether it is
// shown, whether its window has the focus, its title and icon, and one browser notification. It
// never sees other tabs. The browser version is chosen at compile time; tests use a fake.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tab_presence_stub.dart' if (dart.library.js_interop) 'tab_presence_web.dart';

/// [ask]: the browser has not been asked yet.
enum NotifyPermission { unsupported, ask, granted, denied }

abstract class TabPresence {
  /// [onVisible] is called with false when the tab is hidden and true when it is shown again;
  /// [onFocus] with false when the window loses the focus to something outside the page.
  void watch(void Function(bool visible) onVisible, {void Function(bool focused)? onFocus});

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

/// Blur that the app itself causes (the browser's permission question, a sign-in popup) is not the
/// student leaving: run such work inside [during].
class WebBlurHold {
  int _holds = 0;

  bool _untilFocus = false;

  bool get held => _holds > 0 || _untilFocus;

  /// For a window of the browser (the file picker) that cannot say when it was closed: ignore
  /// blurs until the page has the focus again.
  void untilFocus() => _untilFocus = true;

  void focused() => _untilFocus = false;

  Future<T> during<T>(Future<T> Function() work) async {
    _holds++;
    try {
      return await work();
    } finally {
      _holds--;
    }
  }
}

final webBlurHoldProvider = Provider<WebBlurHold>((ref) => WebBlurHold());
