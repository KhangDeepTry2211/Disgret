// 1.2 Reel library rules (spec 035): which clips can be shown and which downloaded ones go.
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/services/reel_cache.dart';

void main() {
  Reel clip(String id, {bool cloud = false}) => Reel.fromMap({
    'id': id,
    'title': id,
    'tags': ['career'],
    'lengthSec': 20,
    'context': ['start'],
    if (cloud) ...{'source': 'cloud', 'url': 'clips/$id.mp4', 'bytes': 10, 'sha256': 'ab'},
    if (!cloud) 'assetPath': 'assets/reels/$id.mp4',
  });

  group('manifest', () {
    test('a cloud clip carries its address, size and hash; an older one is inside the app', () {
      final cloud = clip('k1', cloud: true);
      final inside = clip('r1');

      expect(
        (cloud.isCloud, cloud.url, cloud.bytes, cloud.sha256),
        (true, 'clips/k1.mp4', 10, 'ab'),
      );
      expect((inside.isCloud, inside.assetPath, inside.bytes), (false, 'assets/reels/r1.mp4', 0));
    });
  });

  group('available', () {
    final all = [clip('r1'), clip('k1', cloud: true), clip('k2', cloud: true)];

    List<String> ids({Set<String> cached = const {}, bool enabled = true, bool down = false}) => [
      for (final reel in ReelCachePolicy.available(
        all,
        cached: cached,
        cloudEnabled: enabled,
        cloudDown: down,
      ))
        reel.id,
    ];

    test('with an address every clip can be chosen', () => expect(ids(), ['r1', 'k1', 'k2']));

    test('without an address only the clips inside the app and the downloaded ones', () {
      expect(ids(enabled: false), ['r1']);
      expect(ids(enabled: false, cached: {'k2'}), ['r1', 'k2']);
    });

    test('after a failed download the cloud is left out, downloaded clips stay', () {
      expect(ids(down: true), ['r1']);
      expect(ids(down: true, cached: {'k1'}), ['r1', 'k1']);
    });

    test('the cloud is down for five minutes only', () {
      final failed = DateTime(2026, 12, 4, 10);

      expect(ReelCachePolicy.isDown(null, failed), isFalse);
      expect(ReelCachePolicy.isDown(failed, failed.add(const Duration(minutes: 4))), isTrue);
      expect(ReelCachePolicy.isDown(failed, failed.add(const Duration(minutes: 5))), isFalse);
    });
  });

  group('toEvict', () {
    final base = DateTime(2026, 12, 4);
    CachedClip cached(String id, int bytes, int minutes) => CachedClip(
      id: id,
      bytes: bytes,
      usedAt: base.add(Duration(minutes: minutes)),
    );

    test('nothing goes while the clips fit', () {
      expect(
        ReelCachePolicy.toEvict([cached('a', 60, 1), cached('b', 40, 2)], limit: 100),
        isEmpty,
      );
    });

    test('the least recently used go first, only as many as needed', () {
      final evict = ReelCachePolicy.toEvict([
        cached('new', 60, 9),
        cached('old', 60, 1),
        cached('mid', 60, 5),
      ], limit: 130);

      expect(evict, ['old']);
    });

    test('the clip that is playing is never deleted', () {
      final evict = ReelCachePolicy.toEvict(
        [cached('playing', 90, 1), cached('other', 90, 2)],
        limit: 100,
        keep: {'playing'},
      );

      expect(evict, ['other']);
    });
  });
}
