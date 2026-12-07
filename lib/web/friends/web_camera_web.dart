// 6.4 The browser's camera (spec 038): getUserMedia into a video element, a frame drawn to a canvas.
// Nothing leaves the page here; PhotoPrep re-encodes the frame before anything is sent.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'web_camera.dart';

WebCamera createWebCamera() => _BrowserCamera();

int _views = 0;

class _BrowserCamera implements WebCamera {
  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;
  String? _viewType;

  static const int _maxSide = 1280;

  @override
  Future<CameraStart> open() async {
    try {
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(web.MediaStreamConstraints(video: true.toJS, audio: false.toJS))
          .toDart;
      final video = web.HTMLVideoElement()
        ..autoplay = true
        ..muted = true
        ..playsInline = true
        ..srcObject = stream;
      video.style
        ..width = '100%'
        ..height = '100%'
        // The whole frame is shown, because the whole frame is what gets sent.
        ..objectFit = 'contain';
      final type = 'disgret-camera-${_views++}';
      ui_web.platformViewRegistry.registerViewFactory(type, (int _) => video);
      _stream = stream;
      _video = video;
      _viewType = type;
      return CameraStart.ok;
    } on Object catch (error) {
      debugPrint('Camera not available: $error');
      return cameraStartFromError('$error');
    }
  }

  @override
  Widget preview() => HtmlElementView(viewType: _viewType!);

  @override
  Future<Uint8List?> capture() async {
    final video = _video;
    if (video == null || video.videoWidth == 0) return null;
    final scale = math.min(1.0, _maxSide / math.max(video.videoWidth, video.videoHeight));
    final width = (video.videoWidth * scale).round();
    final height = (video.videoHeight * scale).round();
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    final context = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (context == null) return null;
    context.drawImage(video, 0, 0, width, height);
    final url = canvas.toDataURL('image/jpeg', 0.9.toJS);
    return base64Decode(url.substring(url.indexOf(',') + 1));
  }

  @override
  void close() {
    final tracks = _stream?.getTracks().toDart ?? const <web.MediaStreamTrack>[];
    for (final track in tracks) {
      track.stop();
    }
    _video?.srcObject = null;
    _stream = null;
    _video = null;
  }
}
