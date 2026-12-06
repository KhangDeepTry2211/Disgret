// 1.2 Downloading reel clips (spec 035): checked against the manifest, kept on the phone, never
// blocking. A fake host stands in for the network.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/data/models/reel.dart';
import 'package:focus_app/services/reel_store.dart';

void main() {
  late Directory directory;
  late int requests;
  final bytes = utf8.encode('a short clip');

  Reel reel(String id, {List<int>? content, String? hash}) {
    final data = content ?? bytes;
    return Reel.fromMap({
      'id': id,
      'title': id,
      'tags': ['career'],
      'lengthSec': 20,
      'context': ['start'],
      'source': 'cloud',
      'url': 'clips/$id.mp4',
      'bytes': data.length,
      'sha256': hash ?? sha256.convert(data).toString(),
    });
  }

  ReelStore store({
    Future<ClipResponse> Function(Uri url)? open,
    Duration stall = const Duration(seconds: 1),
    int limit = 1 << 30,
  }) => ReelStore(
    directory: directory,
    baseUrl: 'https://clips.example.test/',
    stall: stall,
    limitBytes: limit,
    open: (url) {
      requests++;
      return open?.call(url) ?? Future.value(ClipResponse(200, Stream.value(bytes)));
    },
  );

  setUp(() async {
    requests = 0;
    directory = await Directory.systemTemp.createTemp('reel_store_test');
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('a clip is downloaded once, then played from the phone', () async {
    final subject = store();

    final first = await subject.ensure(reel('k1'));
    final second = await subject.ensure(reel('k1'));

    expect(first!.readAsBytesSync(), bytes);
    expect(second!.path, first.path);
    expect(requests, 1);
    expect(await subject.cachedIds(), {'k1'});
  });

  test('the request asks for the relative address and nothing else', () async {
    Uri? asked;
    await store(
      open: (url) {
        asked = url;
        return Future.value(ClipResponse(200, Stream.value(bytes)));
      },
    ).ensure(reel('k1'));

    expect(asked.toString(), 'https://clips.example.test/clips/k1.mp4');
  });

  test('two asks for the same clip share one download', () async {
    final subject = store();

    await Future.wait([subject.ensure(reel('k1')), subject.ensure(reel('k1'))]);

    expect(requests, 1);
  });

  test('a file that does not match its hash is refused and removed', () async {
    final subject = store(
      open: (_) => Future.value(ClipResponse(200, Stream.value(utf8.encode('other')))),
    );

    expect(await subject.ensure(reel('k1')), isNull);
    expect(await subject.cachedIds(), isEmpty);
    expect(directory.listSync(), isEmpty);
  });

  test('a wrong size or a missing hash is refused', () async {
    final subject = store();

    expect(await subject.ensure(reel('k1', hash: 'f' * 64)), isNull);
    expect(
      await subject.ensure(
        Reel.fromMap({
          'id': 'k2',
          'title': 'k2',
          'tags': ['career'],
          'lengthSec': 20,
          'context': ['start'],
          'source': 'cloud',
          'url': 'clips/k2.mp4',
        }),
      ),
      isNull,
    );
  });

  test('a refused request, an error and a stall all give null', () async {
    expect(
      await store(open: (_) => Future.value(ClipResponse(404, const Stream.empty())))
          .ensure(reel('a')),
      isNull,
    );
    expect(
      await store(open: (_) => Future.error(const SocketException('offline'))).ensure(reel('b')),
      isNull,
    );
    expect(
      await store(
        stall: const Duration(milliseconds: 50),
        open: (_) => Future.value(ClipResponse(200, StreamController<List<int>>().stream)),
      ).ensure(reel('c')),
      isNull,
    );
    expect(
      await store(
        stall: const Duration(milliseconds: 50),
        open: (_) => Completer<ClipResponse>().future,
      ).ensure(reel('d')),
      isNull,
    );
    expect(directory.listSync().where((entity) => entity.path.endsWith('.part')), isEmpty);
  });

  test('a clip inside the app is not downloaded', () async {
    final inside = Reel.fromMap({
      'id': 'r1',
      'title': 'r1',
      'tags': ['career'],
      'lengthSec': 20,
      'context': ['start'],
      'assetPath': 'assets/reels/r1.mp4',
    });

    expect(await store().ensure(inside), isNull);
    expect(requests, 0);
  });

  test('past the limit the least recently used clip goes, never the one just fetched', () async {
    final subject = store(limit: bytes.length * 2);
    final a = await subject.ensure(reel('a'));
    a!.setLastModifiedSync(DateTime(2026, 12, 1));
    final b = await subject.ensure(reel('b'));
    b!.setLastModifiedSync(DateTime(2026, 12, 2));

    await subject.ensure(reel('c'));

    expect(await subject.cachedIds(), {'b', 'c'});
    expect(await subject.sizeBytes(), bytes.length * 2);
  });

  test('clearing removes every downloaded clip', () async {
    final subject = store();
    await subject.ensure(reel('k1'));

    await subject.clear();

    expect(await subject.cachedIds(), isEmpty);
    expect(await subject.sizeBytes(), 0);
  });
}
