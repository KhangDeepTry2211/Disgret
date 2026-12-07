// 6.4 Pictures in the browser (spec 038 FR-042): choosing a file and making any picture the only
// form that may leave the device (an upright JPEG without metadata, within a size). The browser
// decodes and encodes off the page's thread, so a large photo does not freeze it. The browser
// version is chosen at compile time; tests use the Dart encoder of the phone.
import 'dart:typed_data';
import 'dart:ui' show Rect, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/photo_prep.dart';
import 'web_pictures_stub.dart' if (dart.library.js_interop) 'web_pictures_web.dart';

/// Why a picture was refused.
enum PictureProblem {
  /// Not an image this browser can read.
  unreadable,

  /// An iPhone HEIC/HEIF file, which most browsers cannot read.
  heic,

  /// Larger than [WebPictures.maxInput].
  tooLarge,
}

/// Where the work stands, for the progress bar.
enum PictureStage { reading, shrinking, compressing }

class PictureLimits {
  const PictureLimits({required this.maxBytes, required this.maxSide});

  final int maxBytes;
  final int maxSide;

  /// A moment (spec 034).
  static const PictureLimits moment = PictureLimits(
    maxBytes: PhotoPrep.maxBytes,
    maxSide: PhotoPrep.maxSide,
  );

  /// A redacted grade sheet (spec 038 FR-059): small print has to stay readable.
  static const PictureLimits proof = PictureLimits(maxBytes: 307200, maxSide: 1600);
}

class PictureResult {
  const PictureResult.ready(Uint8List this.jpeg) : problem = null;
  const PictureResult.refused(PictureProblem this.problem) : jpeg = null;

  final Uint8List? jpeg;
  final PictureProblem? problem;
}

abstract class WebPictures {
  /// The largest file that is opened at all.
  static const int maxInput = 40 * 1024 * 1024;

  /// Lets the student choose a picture file. Null when they close the window.
  Future<PictureResult?> pick(PictureLimits limits, {void Function(PictureStage)? onStage});

  /// Paints [boxes] (fractions of the width and height) solid black into the pixels and re-encodes
  /// within [limits]: what was covered is gone from the file.
  Future<PictureResult> redact(Uint8List jpeg, List<Rect> boxes, PictureLimits limits);

  /// Makes bytes already in memory (a camera frame) fit [limits].
  Future<PictureResult> prepare(
    Uint8List input,
    PictureLimits limits, {
    void Function(PictureStage)? onStage,
  });
}

/// Width and height written in a JPEG's frame header, or null.
Size? jpegSize(Uint8List jpeg) {
  var i = 2;
  while (i + 9 < jpeg.length) {
    if (jpeg[i] != 0xFF) return null;
    final marker = jpeg[i + 1];
    // Start-of-frame markers, without the table markers that share the range.
    if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
      final height = (jpeg[i + 5] << 8) | jpeg[i + 6];
      final width = (jpeg[i + 7] << 8) | jpeg[i + 8];
      return Size(width.toDouble(), height.toDouble());
    }
    i += 2 + ((jpeg[i + 2] << 8) | jpeg[i + 3]);
  }
  return null;
}

/// True for the container of iPhone photos, whatever the file is called.
bool looksLikeHeic(Uint8List head) {
  if (head.length < 12 || String.fromCharCodes(head.sublist(4, 8)) != 'ftyp') return false;
  const brands = {'heic', 'heix', 'hevc', 'hevx', 'heim', 'heis', 'mif1', 'msf1'};
  return brands.contains(String.fromCharCodes(head.sublist(8, 12)));
}

final webPicturesProvider = Provider<WebPictures>((ref) => createWebPictures());
