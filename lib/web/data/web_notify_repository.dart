// 6.2 Whether the student turned the away notification on (spec 038 FR-021). It stays on this
// browser: the key is not in SyncScope.profileKeys.
import 'package:hive/hive.dart';

import '../../data/hive_boxes.dart';

class WebNotifyRepository {
  static const String key = 'web_away_notify';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  bool get on => _box.get(key) == true;

  Future<void> save(bool value) => _box.put(key, value);
}
