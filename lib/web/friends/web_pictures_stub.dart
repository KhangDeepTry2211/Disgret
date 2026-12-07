// 6.4 Outside a browser (tests): no file window, and the phone's Dart encoder does the work.
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:image/image.dart' as img;

import '../../services/photo_prep.dart';
import 'web_pictures.dart';

WebPictures createWebPictures() => DartPictures();

class DartPictures implements WebPictures {
  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async =>
      null;

  @override
  Future<PictureResult> redact(Uint8List jpeg, List<Rect> boxes, PictureLimits limits) async {
    final picture = img.decodeJpg(jpeg);
    if (picture == null) return const PictureResult.refused(PictureProblem.unreadable);
    for (final box in boxes) {
      img.fillRect(
        picture,
        x1: (box.left * picture.width).floor(),
        y1: (box.top * picture.height).floor(),
        x2: (box.right * picture.width).ceil() - 1,
        y2: (box.bottom * picture.height).ceil() - 1,
        color: img.ColorRgb8(0, 0, 0),
      );
    }
    return prepare(img.encodeJpg(picture, quality: 90), limits);
  }

  @override
  Future<PictureResult> prepare(
    Uint8List input,
    PictureLimits limits, {
    void Function(PictureStage)? onStage,
  }) async {
    if (input.length > WebPictures.maxInput) {
      return const PictureResult.refused(PictureProblem.tooLarge);
    }
    onStage?.call(PictureStage.reading);
    final jpeg = PhotoPrep.prepare(input, maxBytes: limits.maxBytes, maxSide: limits.maxSide);
    if (jpeg != null) return PictureResult.ready(jpeg);
    return PictureResult.refused(
      looksLikeHeic(input) ? PictureProblem.heic : PictureProblem.unreadable,
    );
  }
}
