// 6.2 Web theme choice (spec 038): "light" or "dark" in the profile box. Absent means "follow the
// operating system". The key is not in SyncScope.profileKeys, so it stays on this browser.
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:hive/hive.dart';

import '../../data/hive_boxes.dart';

class WebThemeRepository {
  static const String key = 'web_theme_mode';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  /// Null until the student chooses: the app then follows the OS.
  ThemeMode? get saved => switch (_box.get(key)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => null,
  };

  Future<void> save(ThemeMode mode) => _box.put(key, mode.name);
}
