// The picture tests compare Windows rendering and CI runs on Linux, so every test file that
// compares a picture must be limited to Windows.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every file that compares pictures runs on Windows only', () {
    // Split so that this file does not match itself.
    const compare =
        'matchesGolden'
        'File(';
    final files = [
      for (final entry in Directory('test').listSync(recursive: true))
        if (entry is File &&
            entry.path.endsWith('_test.dart') &&
            entry.readAsStringSync().contains(compare))
          entry,
    ];
    expect(files, isNotEmpty);
    expect([
      for (final file in files)
        if (!file.readAsStringSync().contains("@TestOn('windows')")) file.path,
    ], isEmpty);
  });
}
