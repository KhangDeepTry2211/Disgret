// 6.4 Chuẩn bị ảnh (spec 034 FR-005, research.md R4): turns a camera or gallery picture into the
// only form that may leave the phone: an upright JPEG, long side at most 1080 px, at most 200 KB,
// re-encoded from pixels so that no EXIF or location data survives.
// Tests: test/photo_prep_test.dart.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PhotoPrep {
  PhotoPrep._();

  static const int maxBytes = 204800;
  static const int maxSide = 1080;
  static const List<int> _qualities = [85, 75, 65, 55, 45, 40];
  static const double _shrink = 0.85;
  static const int _smallestSide = 64;

  /// The picture ready to send, or null when [input] is not a readable image. The limits default to
  /// those of a moment.
  static Uint8List? prepare(
    Uint8List input, {
    int maxBytes = PhotoPrep.maxBytes,
    int maxSide = PhotoPrep.maxSide,
  }) {
    final img.Image? decoded;
    try {
      decoded = img.decodeImage(input);
    } on Object {
      return null;
    }
    if (decoded == null) return null;
    // Turn the pixels the way the camera meant before the orientation tag is dropped.
    var picture = img.bakeOrientation(decoded.frames.first);
    if (math.max(picture.width, picture.height) > maxSide) picture = _resize(picture, maxSide);
    picture = _flatten(picture);
    while (true) {
      for (final quality in _qualities) {
        final bytes = img.encodeJpg(picture, quality: quality);
        if (bytes.length <= maxBytes) return bytes;
      }
      final side = (math.max(picture.width, picture.height) * _shrink).floor();
      if (side < _smallestSide) return null;
      picture = _resize(picture, side);
    }
  }

  static img.Image _resize(img.Image picture, int side) {
    final wide = picture.width >= picture.height;
    return img.copyResize(
      picture,
      width: wide ? side : null,
      height: wide ? null : side,
      interpolation: img.Interpolation.average,
    );
  }

  /// A new RGB picture on white: it carries the pixels only, no metadata of any kind.
  static img.Image _flatten(img.Image source) {
    final clean = img.Image(width: source.width, height: source.height);
    img.fill(clean, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(clean, source);
    return clean;
  }
}
