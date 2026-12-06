// 6.2 Dizzy's measurements in the profile box (spec 037 FR-007). Not in the sync journal, not in
// the phone-bound keys: sign-out and "Xoá toàn bộ dữ liệu" both remove them.
import 'package:hive/hive.dart';

import '../../services/diji_config.dart';
import '../hive_boxes.dart';
import '../models/diji_reaction.dart';

class DijiReactionRepository {
  static const String _key = 'diji_reactions';
  static const String _copyKey = 'diji_copy_last';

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

  /// Replaces what [feature] still has planned for the future with [planned]; delivered ones stay.
  Future<void> replacePlanned(DijiFeature feature, DateTime now, List<DijiReaction> planned) =>
      _save([
        for (final item in reactions.items)
          if (!(item.feature == feature && !item.delivered && item.plannedAt.isAfter(now))) item,
        ...planned,
      ]);

  /// What was due by [now] counts as delivered, at its planned time (the phone says nothing else
  /// when the app was not running).
  Future<void> markDue(DateTime now) => _save([
    for (final item in reactions.items)
      !item.delivered && !item.plannedAt.isAfter(now)
          ? item.copyWith(deliveredAt: item.plannedAt)
          : item,
  ]);

  /// The student went back (ladder): what was delivered counts as answered, what was still ahead
  /// is dropped.
  Future<void> answerAndDropAhead(DijiFeature feature, DateTime now) async {
    await markDue(now);
    await _save([
      for (final item in reactions.items)
        if (!(item.feature == feature && !item.delivered)) item,
    ]);
    await answerOpen(feature, now);
  }

  /// Delivered, unanswered ones whose notification is no longer in the shade were swiped away.
  /// Approximate: a tap that has not been handled yet looks the same (docs/architecture).
  Future<void> markSwiped(DijiFeature feature, Set<int> activeIds) => _save([
    for (final item in reactions.items)
      item.feature == feature &&
              item.delivered &&
              item.answeredAt == null &&
              !item.swiped &&
              !activeIds.contains(item.notificationId)
          ? item.copyWith(swiped: true)
          : item,
  ]);

  /// A run of swipes was acted on: it no longer counts.
  Future<void> markHandled(DijiFeature feature) => _save([
    for (final item in reactions.items)
      item.feature == feature && item.swiped ? item.copyWith(handled: true) : item,
  ]);

  /// The last variant used for each situation and tone, so the next one differs.
  Map<String, int> get lastVariants {
    final value = _box.get(_copyKey);
    if (value is! Map) return {};
    return {
      for (final entry in value.entries)
        if (entry.key is String && entry.value is int) entry.key as String: entry.value as int,
    };
  }

  Future<void> saveLastVariant(String key, int index) =>
      _box.put(_copyKey, {...lastVariants, key: index});
}
