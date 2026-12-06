// 6.4 Ảnh trên máy (spec 034, data-model.md `friend_photos`): the owner's copies, friends' images
// kept until they expire, the photos opened in the story viewer, and the names shown in the
// blocked list. User data: sign-out and "Xoá toàn bộ dữ liệu" clear the box; nothing here is
// synced.
import 'dart:typed_data';

import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import '../models/friends.dart';

class FriendPhotoRepository {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.friendPhotos);

  static const String _mine = 'mine:';
  static const String _seen = 'seen:';
  static const String _blocked = 'blocked:';
  static const String _viewed = 'viewed:';

  static Uint8List? _bytes(Object? value) =>
      value is List ? Uint8List.fromList(value.cast<int>()) : null;

  Iterable<String> _keys(String prefix) => [
    for (final key in _box.keys)
      if (key is String && key.startsWith(prefix)) key,
  ];

  // The owner's own copies.

  Future<void> saveMine(FriendPhoto photo, Uint8List image) =>
      _box.put('$_mine${photo.id}', {...photo.toMap(), 'bytes': image});

  /// [owner]'s copies only, so another account on this phone never sees them.
  List<FriendPhoto> mine(String owner) => [
    for (final key in _keys(_mine))
      if ((_box.get(key) as Map)['owner'] == owner) FriendPhoto.fromMap(_box.get(key) as Map),
  ];

  Uint8List? myImage(String id) => _bytes((_box.get('$_mine$id') as Map?)?['bytes']);

  Future<void> deleteMine(String id) => _box.delete('$_mine$id');

  // Friends' images, so that each one is downloaded once.

  Uint8List? seenImage(String id) => _bytes((_box.get('$_seen$id') as Map?)?['bytes']);

  Future<void> saveSeen(String id, Uint8List image, DateTime expiresAt) =>
      _box.put('$_seen$id', {'bytes': image, 'expiresAt': expiresAt.millisecondsSinceEpoch});

  /// Drops cached images that expired or are no longer in [keep].
  Future<void> pruneSeen(Set<String> keep, DateTime now) async {
    final gone = [
      for (final key in _keys(_seen))
        if (!keep.contains(key.substring(_seen.length)) ||
            ((_box.get(key) as Map)['expiresAt'] as int? ?? 0) <= now.millisecondsSinceEpoch)
          key,
    ];
    await _box.deleteAll(gone);
  }

  // Photos shown in the story viewer (2026-12-06), kept until they expire, so the sea band's ring
  // can go pale. Never sent online.

  /// Ids of photos already shown that have not expired by [now].
  Set<String> viewed(DateTime now) => {
    for (final key in _keys(_viewed))
      if ((_box.get(key) as int? ?? 0) > now.millisecondsSinceEpoch) key.substring(_viewed.length),
  };

  Future<void> markViewed(FriendPhoto photo) =>
      _box.put('$_viewed${photo.id}', photo.expiresAt.millisecondsSinceEpoch);

  Future<void> pruneViewed(DateTime now) => _box.deleteAll([
    for (final key in _keys(_viewed))
      if ((_box.get(key) as int? ?? 0) <= now.millisecondsSinceEpoch) key,
  ]);

  // Names for the blocked list (the server keeps ids only).

  String blockedName(String uid) => _box.get('$_blocked$uid') as String? ?? '';

  Future<void> saveBlockedName(String uid, String name) => _box.put('$_blocked$uid', name);

  Future<void> deleteBlockedName(String uid) => _box.delete('$_blocked$uid');

  Future<void> clear() => _box.clear();
}
