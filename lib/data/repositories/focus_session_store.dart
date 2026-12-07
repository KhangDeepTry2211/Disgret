// 3.1 The Focus session in progress, kept so a reload or a closed browser tab can resume it
// (spec 038). One record in the profile box; the key is not in SyncScope.profileKeys, so it stays
// in this browser, and "clear all data" and sign-out remove it with the box.
import 'package:hive/hive.dart';

import '../hive_boxes.dart';

class FocusSessionStore {
  static const String key = 'web_running_session';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  Map<String, dynamic>? read() {
    final value = _box.get(key);
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<void> save(Map<String, dynamic> snapshot) => _box.put(key, snapshot);

  Future<void> clear() => _box.delete(key);
}
