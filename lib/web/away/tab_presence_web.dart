// 3.2 The browser's tab (spec 038): visibilitychange and pagehide, document.title, the favicon
// link and the Notification API.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../dizzy/dizzy_art.dart';
import '../dizzy/dizzy_expression.dart';
import 'tab_presence.dart';

TabPresence createTabPresence() => _BrowserTab();

class _BrowserTab implements TabPresence {
  JSFunction? _visibility;
  JSFunction? _pageHide;
  JSFunction? _blur;
  JSFunction? _focus;
  web.Notification? _notification;

  String? _title;
  String? _iconHref;
  String? _iconType;

  @override
  void watch(void Function(bool visible) onVisible, {void Function(bool focused)? onFocus}) {
    _unwatch();
    final visibility = ((web.Event _) => onVisible(web.document.visibilityState != 'hidden')).toJS;
    final pageHide = ((web.Event _) => onVisible(false)).toJS;
    if (onFocus != null) {
      // A frame of this page taking the focus also blurs the window, but the page keeps it.
      final blur = ((web.Event _) {
        if (!web.document.hasFocus()) onFocus(false);
      }).toJS;
      final focus = ((web.Event _) => onFocus(true)).toJS;
      web.window.addEventListener('blur', blur);
      web.window.addEventListener('focus', focus);
      _blur = blur;
      _focus = focus;
    }
    web.document.addEventListener('visibilitychange', visibility);
    web.window.addEventListener('pagehide', pageHide);
    _visibility = visibility;
    _pageHide = pageHide;
  }

  void _unwatch() {
    if (_visibility != null) web.document.removeEventListener('visibilitychange', _visibility);
    if (_pageHide != null) web.window.removeEventListener('pagehide', _pageHide);
    if (_blur != null) web.window.removeEventListener('blur', _blur);
    if (_focus != null) web.window.removeEventListener('focus', _focus);
  }

  web.HTMLLinkElement? get _icon =>
      web.document.querySelector('link[rel="icon"]') as web.HTMLLinkElement?;

  /// Dizzy looking out of the tab: the still layers of the "Năn nỉ" face in one SVG.
  static String get _waitingIcon {
    const e = DizzyExpression.sad;
    final layers = [
      DizzyArt.lamp(e),
      DizzyArt.tail(),
      DizzyArt.body(e),
      DizzyArt.eyes(e),
      DizzyArt.face(e),
    ].join();
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 130 130">$layers</svg>';
    return 'data:image/svg+xml,${Uri.encodeComponent(svg)}';
  }

  @override
  void showAway(String title) {
    _title ??= web.document.title;
    web.document.title = title;
    final icon = _icon;
    if (icon == null) return;
    _iconHref ??= icon.href;
    _iconType ??= icon.type;
    icon.type = 'image/svg+xml';
    icon.href = _waitingIcon;
  }

  @override
  void showHere() {
    final title = _title;
    if (title != null) web.document.title = title;
    final icon = _icon;
    final href = _iconHref;
    if (icon != null && href != null) {
      icon.type = _iconType ?? 'image/png';
      icon.href = href;
    }
    _title = null;
    _iconHref = null;
    _iconType = null;
  }

  bool get _hasNotifications => globalContext.has('Notification');

  static NotifyPermission _permissionOf(String value) => switch (value) {
    'granted' => NotifyPermission.granted,
    'denied' => NotifyPermission.denied,
    _ => NotifyPermission.ask,
  };

  @override
  NotifyPermission get notifyPermission =>
      _hasNotifications ? _permissionOf(web.Notification.permission) : NotifyPermission.unsupported;

  @override
  Future<NotifyPermission> requestNotifyPermission() async {
    if (!_hasNotifications) return NotifyPermission.unsupported;
    final answer = await web.Notification.requestPermission().toDart;
    return _permissionOf(answer.toDart);
  }

  @override
  void notify(String title, String body) {
    if (notifyPermission != NotifyPermission.granted) return;
    try {
      _notification = web.Notification(
        title,
        web.NotificationOptions(body: body, tag: 'disgret-away'),
      );
    } on Object {
      // Some browsers only allow notifications from a service worker; the tab title still says it.
    }
  }

  @override
  void closeNotification() {
    _notification?.close();
    _notification = null;
  }

  @override
  void dispose() {
    _unwatch();
    closeNotification();
    showHere();
  }
}
