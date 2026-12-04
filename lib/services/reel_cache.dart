// 1.2 Which clips can be shown, and which downloaded ones to drop (spec 035, ADR-0020): pure rules,
// unit-tested in test/reel_cache_test.dart. Files and network are in reel_store.dart.
import '../data/models/reel.dart';

/// A downloaded clip on the phone.
class CachedClip {
  const CachedClip({required this.id, required this.bytes, required this.usedAt});

  final String id;
  final int bytes;

  /// When it was last downloaded or shown.
  final DateTime usedAt;
}

class ReelCachePolicy {
  const ReelCachePolicy._();

  /// The most the downloaded clips may take (spec 035 FR, US3).
  static const int limitBytes = 200 * 1000 * 1000;

  /// After a failed download, cloud clips are left out for this long (no network, host down).
  static const Duration downFor = Duration(minutes: 5);

  /// How long a download may stall before the student gets a clip from the phone instead.
  static const Duration stall = Duration(seconds: 8);

  static bool isDown(DateTime? failedAt, DateTime now) =>
      failedAt != null && now.difference(failedAt) < downFor;

  /// The clips that can be chosen: the ones inside the app, the downloaded ones, and the cloud
  /// ones only while the address is set and the last download did not fail.
  static List<Reel> available(
    List<Reel> all, {
    required Set<String> cached,
    required bool cloudEnabled,
    required bool cloudDown,
  }) => [
    for (final reel in all)
      if (!reel.isCloud || cached.contains(reel.id) || (cloudEnabled && !cloudDown)) reel,
  ];

  /// The ids to delete so that what stays is within [limit], the least recently used first. A clip
  /// in [keep] (the one playing) is never deleted.
  static List<String> toEvict(
    List<CachedClip> cached, {
    int limit = limitBytes,
    Set<String> keep = const {},
  }) {
    var total = cached.fold(0, (sum, clip) => sum + clip.bytes);
    final oldestFirst = [...cached]..sort((a, b) => a.usedAt.compareTo(b.usedAt));
    final evict = <String>[];
    for (final clip in oldestFirst) {
      if (total <= limit) break;
      if (keep.contains(clip.id)) continue;
      evict.add(clip.id);
      total -= clip.bytes;
    }
    return evict;
  }
}
