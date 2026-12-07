// 6.4 Outside a browser there is no web camera: picking a file still works.
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'web_camera.dart';

WebCamera createWebCamera() => _NoCamera();

class _NoCamera implements WebCamera {
  @override
  Future<CameraStart> open() async => CameraStart.missing;

  @override
  Widget preview() => const SizedBox.shrink();

  @override
  Future<Uint8List?> capture() async => null;

  @override
  void close() {}
}
