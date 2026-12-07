// 6.4 The computer's camera for a moment (spec 038 FR-042, board WebSnap). A desktop browser's file
// picker has no camera, so the page opens it itself. The browser version is chosen at compile
// time; tests use a fake.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'web_camera_stub.dart' if (dart.library.js_interop) 'web_camera_web.dart';

abstract class WebCamera {
  /// Asks for the camera and starts it. False when there is none or the student said no.
  Future<bool> open();

  /// The live picture; only after [open] returned true.
  Widget preview();

  /// A JPEG of what the camera shows now, or null.
  Future<Uint8List?> capture();

  /// Turns the camera off. Safe to call more than once.
  void close();
}

final webCameraProvider = Provider<WebCamera Function()>((ref) => createWebCamera);
