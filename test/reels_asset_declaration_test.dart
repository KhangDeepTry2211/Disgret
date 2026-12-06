// 2.2 Reel clips inside the app (spec 035, spec 038 FR-024): every clip file in assets/reels/ is
// declared in pubspec.yaml for the phones only, so the web build bundles none of them, and every
// declared file exists.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Reads the `assets:` list of pubspec.yaml: plain entries and `path:` entries with `platforms`.
  Map<String, List<String>?> declared() {
    final lines = File('pubspec.yaml').readAsLinesSync();
    final result = <String, List<String>?>{};
    var inAssets = false;
    String? current;
    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.trim().startsWith('#') || line.trim().isEmpty) continue;
      if (line == '  assets:') {
        inAssets = true;
        continue;
      }
      if (!inAssets) continue;
      final plain = RegExp(r'^    - (?!path:)(\S+)$').firstMatch(line);
      final path = RegExp(r'^    - path: (\S+)$').firstMatch(line);
      final platforms = RegExp(r'^      platforms: \[(.*)\]$').firstMatch(line);
      if (plain != null) {
        current = plain.group(1);
        result[current!] = null;
      } else if (path != null) {
        current = path.group(1);
        result[current!] = <String>[];
      } else if (platforms != null && current != null) {
        result[current] = platforms.group(1)!.split(',').map((p) => p.trim()).toList();
      } else if (!line.startsWith('    ')) {
        break; // the next top-level key under `flutter:`
      }
    }
    return result;
  }

  final clipsOnDisk =
      Directory('assets/reels')
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .where((name) => name.endsWith('.mp4'))
          .toList()
        ..sort();

  test('the whole reels folder is not declared (it would reach the web build)', () {
    expect(declared().keys, isNot(contains('assets/reels/')));
  });

  test('every clip file is declared for android and ios only', () {
    final entries = declared();
    expect(clipsOnDisk, isNotEmpty);
    for (final name in clipsOnDisk) {
      final platforms = entries['assets/reels/$name'];
      expect(
        platforms,
        isNotNull,
        reason: '$name is in assets/reels but not declared in pubspec.yaml',
      );
      expect(platforms!.toSet(), {
        'android',
        'ios',
      }, reason: '$name must be declared with platforms: [android, ios]');
    }
  });

  test('every declared clip exists', () {
    for (final entry in declared().entries) {
      if (!entry.key.startsWith('assets/reels/') || !entry.key.endsWith('.mp4')) continue;
      expect(File(entry.key).existsSync(), isTrue, reason: '${entry.key} is declared but missing');
    }
  });

  test('the manifest is declared for every platform', () {
    expect(declared()['assets/reels/reels.json'], isNull);
    expect(declared().containsKey('assets/reels/reels.json'), isTrue);
  });
}
