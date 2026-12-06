// 6.2 Dizzy's measurements in the profile box (spec 037 FR-007). Not in the sync journal, not in
// the phone-bound keys: sign-out and "Xoá toàn bộ dữ liệu" both remove them.
import 'package:hive/hive.dart';

import '../../services/diji_config.dart';
import '../hive_boxes.dart';
import '../models/diji_reaction.dart';

class DijiReactionRepository {
  static const String _key = 'diji_reactions';

  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.profile);

  DijiReactions get reactions {
    final value = _box.get(_key);
    if (value is! List) return const DijiReactions([]);
    return DijiReactions([
      for (final item in value)
        if (item is Map) DijiReaction.fromMap(Map<String, dynamic>.from(item)),
    ]);
  }

  Future<void> _save(List<DijiReaction> items) {
    final kept = items.length > DijiConfig.maxReactions
        ? items.sublist(items.length - DijiConfig.maxReactions)
        : items;
    return _box.put(_key, [for (final item in kept) item.toMap()]);
  }

  Future<void> add(DijiReaction reaction) => _save([...reactions.items, reaction]);

  Future<void> update(int id, DijiReaction Function(DijiReaction) change) =>
      _save([for (final item in reactions.items) item.id == id ? change(item) : item]);

  /// Marks every delivered, unanswered ladder or daily notification of [feature] as answered.
  Future<void> answerOpen(DijiFeature feature, DateTime now) => _save([
    for (final item in reactions.items)
      item.feature == feature && item.delivered && item.answeredAt == null && !item.swiped
          ? item.copyWith(answeredAt: now)
          : item,
  ]);

  /// The student turned Dizzy off: the latest delivered one of [feature] gets the mark.
  Future<void> markTurnedOff(DijiFeature feature) async {
    final items = reactions.items;
    final index = items.lastIndexWhere((r) => r.feature == feature && r.delivered);
    if (index < 0) return;
    await _save([
      for (var i = 0; i < items.length; i++)
        i == index ? items[i].copyWith(turnedOff: true) : items[i],
    ]);
  }
}
