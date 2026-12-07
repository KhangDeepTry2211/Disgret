// 6.4 The browser's picture pipeline (spec 038): createImageBitmap decodes and resizes away from
// the page's thread, a canvas receives the small picture and toBlob encodes it asynchronously.
// Drawing to a canvas keeps pixels only, so no EXIF or location survives.
import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'web_pictures.dart';

WebPictures createWebPictures() => _BrowserPictures();

class _BrowserPictures implements WebPictures {
  static const List<double> _qualities = [.85, .75, .65, .55, .45, .4];

  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async {
    final file = await _choose();
    if (file == null) return null;
    if (file.size > WebPictures.maxInput) {
      return const PictureResult.refused(PictureProblem.tooLarge);
    }
    return _process(file, limits, onStage);
  }

  @override
  Future<PictureResult> redact(Uint8List jpeg, List<Rect> boxes, PictureLimits limits) =>
      _process(web.Blob([jpeg.toJS].toJS), limits, null, boxes);

  @override
  Future<PictureResult> prepare(
    Uint8List input,
    PictureLimits limits, {
    void Function(PictureStage)? onStage,
  }) {
    if (input.length > WebPictures.maxInput) {
      return Future.value(const PictureResult.refused(PictureProblem.tooLarge));
    }
    final blob = web.Blob([input.toJS].toJS);
    return _process(blob, limits, onStage);
  }

  /// The browser's file window, opened by the press that is being handled.
  Future<web.File?> _choose() {
    final done = Completer<web.File?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = 'image/*,.heic,.heif';
    input.style.display = 'none';
    void finish(web.File? file) {
      if (done.isCompleted) return;
      input.remove();
      done.complete(file);
    }

    input.addEventListener('change', ((web.Event _) => finish(input.files?.item(0))).toJS);
    input.addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
    web.document.body?.append(input);
    input.click();
    return done.future;
  }

  Future<PictureResult> _process(
    web.Blob blob,
    PictureLimits limits,
    void Function(PictureStage)? onStage, [
    List<Rect> boxes = const [],
  ]) async {
    onStage?.call(PictureStage.reading);
    web.ImageBitmap bitmap;
    try {
      bitmap = await web.window.createImageBitmap(blob).toDart;
    } on Object catch (error) {
      debugPrint('Picture not readable: $error');
      return PictureResult.refused(await _refusal(blob));
    }
    onStage?.call(PictureStage.shrinking);
    var side = limits.maxSide;
    try {
      while (side >= 64) {
        final scale = math.min(1.0, side / math.max(bitmap.width, bitmap.height));
        final width = math.max(1, (bitmap.width * scale).round());
        final height = math.max(1, (bitmap.height * scale).round());
        final small = await web.window
            .createImageBitmap(
              bitmap,
              web.ImageBitmapOptions(
                resizeWidth: width,
                resizeHeight: height,
                resizeQuality: 'high',
              ),
            )
            .toDart;
        final canvas = web.HTMLCanvasElement()
          ..width = width
          ..height = height;
        final context = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
        if (context == null) return const PictureResult.refused(PictureProblem.unreadable);
        context
          ..fillStyle = '#ffffff'.toJS
          ..fillRect(0, 0, width, height)
          ..drawImage(small, 0, 0)
          ..fillStyle = '#000000'.toJS;
        small.close();
        for (final box in boxes) {
          context.fillRect(
            (box.left * width).floor(),
            (box.top * height).floor(),
            (box.width * width).ceil(),
            (box.height * height).ceil(),
          );
        }
        onStage?.call(PictureStage.compressing);
        for (final quality in _qualities) {
          final jpeg = await _encode(canvas, quality);
          if (jpeg != null && jpeg.length <= limits.maxBytes) return PictureResult.ready(jpeg);
        }
        side = (math.min(side, math.max(width, height)) * .85).floor();
      }
      return const PictureResult.refused(PictureProblem.unreadable);
    } finally {
      bitmap.close();
    }
  }

  Future<PictureProblem> _refusal(web.Blob blob) async {
    final head = await blob.slice(0, 12).arrayBuffer().toDart;
    return looksLikeHeic(head.toDart.asUint8List())
        ? PictureProblem.heic
        : PictureProblem.unreadable;
  }

  Future<Uint8List?> _encode(web.HTMLCanvasElement canvas, double quality) async {
    final done = Completer<web.Blob?>();
    canvas.toBlob(((web.Blob? blob) => done.complete(blob)).toJS, 'image/jpeg', quality.toJS);
    final blob = await done.future;
    if (blob == null) return null;
    final buffer = await blob.arrayBuffer().toDart;
    return buffer.toDart.asUint8List();
  }
}
