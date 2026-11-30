// 6.2 Diji's settings in the profile box (spec 032). Written without the sync journal: they stay
// on this phone (ADR-0017).
import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import '../models/diji_settings.dart';

class DijiSettingsRepository {
  static const String _key = 'diji_settings';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  DijiSettings get settings {
    final value = _box.get(_key);
    return value is Map
        ? DijiSettings.fromMap(Map<String, dynamic>.from(value))
        : const DijiSettings();
  }

  Future<void> save(DijiSettings settings) => _box.put(_key, settings.toMap());
}
