// 6.2 Choices that belong to this browser (spec 038 T036), in the profile box. None is on the
// SyncScope allow-list, and sign-out keeps them (HiveBoxes.phoneBoundProfileKeys).
import 'package:hive/hive.dart';

import '../../data/hive_boxes.dart';

enum WebPref {
  /// One browser notification while away (FR-021). Off until asked for.
  awayNotify('web_away_notify', false),

  /// Less motion than the system asks for.
  reduceMotion('web_reduce_motion', false),

  /// Dizzy's return screen (FR-022).
  awayOverlay('web_away_overlay', true),

  /// A window that loses the focus counts as leaving (FR-020).
  awayBlur('web_away_blur', true);

  const WebPref(this.key, this.byDefault);

  final String key;
  final bool byDefault;
}

class WebPrefsRepository {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  bool read(WebPref pref) {
    final value = _box.get(pref.key);
    return value is bool ? value : pref.byDefault;
  }

  Future<void> save(WebPref pref, bool value) => _box.put(pref.key, value);
}
