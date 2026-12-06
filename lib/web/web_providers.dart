// 5.4 Providers of the web shell (spec 038).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
