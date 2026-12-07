// The browser's own online and offline events.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'web_network.dart';

class _BrowserNetwork implements WebNetwork {
  JSFunction? _listener;

  @override
  bool get online => web.window.navigator.onLine;

  @override
  void watch(void Function(bool online) onChange) {
    dispose();
    final listener = ((web.Event _) => onChange(online)).toJS;
    _listener = listener;
    web.window.addEventListener('online', listener);
    web.window.addEventListener('offline', listener);
  }

  @override
  void dispose() {
    final listener = _listener;
    if (listener == null) return;
    web.window.removeEventListener('online', listener);
    web.window.removeEventListener('offline', listener);
    _listener = null;
  }
}

WebNetwork createWebNetwork() => _BrowserNetwork();
