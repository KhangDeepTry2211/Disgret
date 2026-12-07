// 6.4 Outside a browser (tests): no file window, and the phone's Dart encoder does the work.
import 'dart:typed_data';

import '../../services/photo_prep.dart';
import 'web_pictures.dart';

WebPictures createWebPictures() => DartPictures();

class DartPictures implements WebPictures {
  @override
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage}) async =>
      null;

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
