// 3.2 Outside a browser there is no tab: everything here does nothing.
import 'tab_presence.dart';

TabPresence createTabPresence() => _NoTab();

class _NoTab implements TabPresence {
  @override
  void watch(void Function(bool visible) onVisible, {void Function(bool focused)? onFocus}) {}

  @override
  void showAway(String title) {}

  @override
  void showHere() {}

  @override
  NotifyPermission get notifyPermission => NotifyPermission.unsupported;

  @override
  Future<NotifyPermission> requestNotifyPermission() async => NotifyPermission.unsupported;

  @override
  void notify(String title, String body) {}

  @override
  void closeNotification() {}

  @override
  void dispose() {}
}
