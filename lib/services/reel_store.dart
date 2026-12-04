// 1.2 Downloaded reel clips (spec 035, ADR-0020): fetch one clip from the static host, check it
// against the manifest, keep it on the phone. The request carries nothing about the student: no
// account, no identifier, no query. Not used on the web, which plays the address directly.
import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../data/models/reel.dart';
import 'reel_cache.dart';

/// What [ReelStore] needs from a download: the status and the bytes.
class ClipResponse {
  const ClipResponse(this.status, this.body);

  final int status;
  final Stream<List<int>> body;
}

typedef ClipOpener = Future<ClipResponse> Function(Uri url);

/// The real download, over HTTPS only.
Future<ClipResponse> openClip(Uri url) async {
  final client = HttpClient()..connectionTimeout = ReelCachePolicy.stall;
  final request = await client.getUrl(url);
  final response = await request.close();
  return ClipResponse(
    response.statusCode,
    response.transform(
      StreamTransformer.fromHandlers(
        handleDone: (sink) {
          client.close();
          sink.close();
        },
      ),
    ),
  );
}

class ReelStore {
  ReelStore({
    required this.directory,
    required String baseUrl,
    ClipOpener? open,
    this.stall = ReelCachePolicy.stall,
    this.limitBytes = ReelCachePolicy.limitBytes,
    DateTime Function()? clock,
  }) : baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl,
       _open = open ?? openClip,
       _clock = clock ?? DateTime.now;

  final Directory directory;
  final String baseUrl;
  final Duration stall;
  final int limitBytes;
  final ClipOpener _open;
  final DateTime Function() _clock;

  /// One download per clip at a time: the next reel is fetched while the first plays.
  final Map<String, Future<File?>> _inFlight = {};

  File _file(String id) => File('${directory.path}${Platform.pathSeparator}$id.mp4');

  /// The ids of the clips on the phone.
  Future<Set<String>> cachedIds() async {
    if (!await directory.exists()) return {};
    return {
      await for (final entity in directory.list())
        if (entity is File && entity.path.endsWith('.mp4'))
          entity.uri.pathSegments.last.replaceFirst('.mp4', ''),
    };
  }

  Future<int> sizeBytes() async {
    var total = 0;
    for (final clip in await _clips()) {
      total += clip.bytes;
    }
    return total;
  }

  Future<List<CachedClip>> _clips() async {
    if (!await directory.exists()) return const [];
    return [
      await for (final entity in directory.list())
        if (entity is File && entity.path.endsWith('.mp4'))
          CachedClip(
            id: entity.uri.pathSegments.last.replaceFirst('.mp4', ''),
            bytes: await entity.length(),
            usedAt: await entity.lastModified(),
          ),
    ];
  }

  /// The clip as a file on the phone, downloaded and checked when it is not there yet. Null when
  /// it could not be had: no network, a stall, a bad status or a file that does not match.
  Future<File?> ensure(Reel reel) {
    if (!reel.isCloud) return Future.value();
    // The callback must not return the future it removes: whenComplete would wait for it.
    return _inFlight[reel.id] ??= _fetch(reel).whenComplete(() {
      _inFlight.remove(reel.id);
    });
  }

  Future<File?> _fetch(Reel reel) async {
    final target = _file(reel.id);
    final part = File('${target.path}.part');
    try {
      if (await target.exists()) {
        if (await target.length() == reel.bytes) {
          await target.setLastModified(_clock());
          return target;
        }
        await target.delete();
      }
      final hash = reel.sha256;
      if (hash == null || reel.bytes <= 0) return null;

      await directory.create(recursive: true);
      final response = await _open(Uri.parse('$baseUrl/${reel.url}')).timeout(stall);
      if (response.status != 200) return null;
      // A stall is a pause of more than [stall] between two pieces.
      final sink = part.openWrite();
      try {
        await sink.addStream(response.body.timeout(stall));
      } finally {
        await sink.close();
      }
      if (await part.length() != reel.bytes ||
          (await sha256.bind(part.openRead()).first).toString() != hash) {
        await part.delete();
        return null;
      }
      await part.rename(target.path);
      await trim(keep: {reel.id});
      return target;
    } on Object catch (error) {
      debugPrint('Clip ${reel.id}: not downloaded ($error)');
      try {
        if (await part.exists()) await part.delete();
      } on Object catch (_) {}
      return null;
    }
  }

  /// Drops the least recently used clips past the limit.
  Future<void> trim({Set<String> keep = const {}}) async {
    for (final id in ReelCachePolicy.toEvict(await _clips(), limit: limitBytes, keep: keep)) {
      final file = _file(id);
      if (await file.exists()) await file.delete();
    }
  }

  /// "Xoá clip đã tải" and "Xoá toàn bộ dữ liệu".
  Future<void> clear() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  }
}
