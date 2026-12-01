// 6.4 What may leave the phone (spec 034 FR-005, SC-002): at most 200 KB, long side at most
// 1080 px, upright, and without EXIF or location.
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_app/services/photo_prep.dart';
import 'package:image/image.dart' as img;

/// Random pixels: the hardest picture to compress.
img.Image _noise(int width, int height) {
  final random = Random(7);
  final picture = img.Image(width: width, height: height);
  for (final pixel in picture) {
    pixel.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
  }
  return picture;
}

/// A camera-like JPEG with a camera name, a position and an orientation tag.
Uint8List _withMetadata(img.Image picture, {int orientation = 1}) {
  picture.exif.imageIfd['Make'] = img.IfdValueAscii('SecretCamera');
  picture.exif.imageIfd.orientation = orientation;
  picture.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('N');
  picture.exif.gpsIfd.setGpsLocation(latitude: 10.7769, longitude: 106.7009);
  return img.encodeJpg(picture, quality: 95);
}

bool _contains(Uint8List bytes, String text) {
  final needle = text.codeUnits;
  outer:
  for (var i = 0; i + needle.length <= bytes.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (bytes[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

void main() {
  test('the test picture really carries a position before preparing', () {
    final input = _withMetadata(img.Image(width: 40, height: 30));
    final decoded = img.decodeJpg(input)!;

    expect(decoded.exif.gpsIfd.isEmpty, isFalse);
    expect(_contains(input, 'SecretCamera'), isTrue);
  });

  test('removes EXIF, position and camera name', () {
    final output = PhotoPrep.prepare(_withMetadata(img.Image(width: 400, height: 300)))!;
    final decoded = img.decodeJpg(output)!;

    expect(decoded.exif.gpsIfd.isEmpty, isTrue);
    expect(decoded.exif.imageIfd.isEmpty, isTrue);
    expect(_contains(output, 'SecretCamera'), isFalse);
    expect(_contains(output, 'Exif'), isFalse);
  });

  test('a large noisy picture comes out under 200 KB with a long side of at most 1080', () {
    final output = PhotoPrep.prepare(img.encodeJpg(_noise(2400, 1800), quality: 100))!;
    final decoded = img.decodeJpg(output)!;

    expect(output.length, lessThanOrEqualTo(PhotoPrep.maxBytes));
    expect(PhotoPrep.maxBytes, 204800);
    expect(max(decoded.width, decoded.height), lessThanOrEqualTo(PhotoPrep.maxSide));
    expect(decoded.width / decoded.height, closeTo(4 / 3, 0.02));
  });

  test('a simple picture keeps 1080 on the long side; a small one is not enlarged', () {
    final big = img.decodeJpg(
      PhotoPrep.prepare(img.encodeJpg(img.Image(width: 1500, height: 3000)))!,
    )!;
    final small = img.decodeJpg(
      PhotoPrep.prepare(img.encodeJpg(img.Image(width: 320, height: 200)))!,
    )!;

    expect((big.width, big.height), (540, 1080));
    expect((small.width, small.height), (320, 200));
  });

  test('turns the pixels upright before dropping the orientation tag', () {
    // Orientation 6: stored on its side, shown rotated by a quarter turn.
    final output = PhotoPrep.prepare(
      _withMetadata(img.Image(width: 400, height: 300), orientation: 6),
    )!;
    final decoded = img.decodeJpg(output)!;

    expect((decoded.width, decoded.height), (300, 400));
  });

  test('accepts a PNG and puts transparency on white', () {
    final png = img.encodePng(img.Image(width: 50, height: 50, numChannels: 4));
    final decoded = img.decodeJpg(PhotoPrep.prepare(png)!)!;

    expect(decoded.getPixel(25, 25).r, greaterThan(240));
  });

  test('returns null for bytes that are not a picture', () {
    expect(PhotoPrep.prepare(Uint8List.fromList(List.filled(64, 3))), isNull);
    expect(PhotoPrep.prepare(Uint8List(0)), isNull);
  });
}
