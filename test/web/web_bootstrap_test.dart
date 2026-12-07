// 5.1 The web page starts Flutter without its deprecated service worker (spec 038): registering it
// sometimes cancelled a start-up request on a slow link and left the page on the loading line.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the start-up script registers no service worker', () {
    final script = File('web/flutter_bootstrap.js').readAsStringSync();
    expect(script, contains('_flutter.loader.load();'));
    expect(script, isNot(contains('serviceWorkerSettings')));
    expect(script, isNot(contains('flutter_service_worker_version')));
  });
}
