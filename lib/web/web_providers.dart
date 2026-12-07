// 5.4 Providers of the web shell (spec 038).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/web_notify_repository.dart';
import 'data/web_theme_repository.dart';

final webThemeRepositoryProvider = Provider<WebThemeRepository>((ref) => WebThemeRepository());

/// The chosen theme: light, dark, or the OS setting on the first run.
class WebThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(webThemeRepositoryProvider).saved ?? ThemeMode.system;

  Future<void> choose(ThemeMode mode) async {
    state = mode;
    await ref.read(webThemeRepositoryProvider).save(mode);
  }
}

final webThemeModeProvider = NotifierProvider<WebThemeModeNotifier, ThemeMode>(
  WebThemeModeNotifier.new,
);

/// The pause button of the running timer: where the keyboard goes when a session starts and when
/// Dizzy's return overlay closes (spec 038 FR-022).
final webTimerFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'focus timer');
  ref.onDispose(node.dispose);
  return node;
});

/// False while the browser tab is hidden (kept by the away guard).
class WebTabVisibleNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool visible) => state = visible;
}

final webTabVisibleProvider = NotifierProvider<WebTabVisibleNotifier, bool>(
  WebTabVisibleNotifier.new,
);

/// The student's wish for one notification while away; the browser's permission is separate.
class WebNotifyNotifier extends Notifier<bool> {
  final WebNotifyRepository _repository = WebNotifyRepository();

  @override
  bool build() => _repository.on;

  Future<void> choose(bool on) async {
    state = on;
    await _repository.save(on);
  }
}

final webNotifyProvider = NotifierProvider<WebNotifyNotifier, bool>(WebNotifyNotifier.new);

/// The navigator above the shell: Dizzy's return screen covers the whole page.
final webNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'web root'),
);
