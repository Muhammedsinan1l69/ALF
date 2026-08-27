import 'dart:typed_data';

import 'package:af_cars/services/photo_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('PhotoService compression', () {
    test('scales large images down and re-encodes as a smaller JPEG', () async {
      final source = img.Image(width: 2400, height: 1800);
      img.fill(source, color: img.ColorRgb8(180, 120, 60));
      // Add noise so the lossless PNG is realistically large compared to the
      // re-encoded JPEG (a flat colour compresses to almost nothing in PNG).
      img.noise(source, 45);
      final png = Uint8List.fromList(img.encodePng(source));

      final compressed = await PhotoService.compressBytes(
        png,
        maxDimension: 1600,
        quality: 80,
      );

      final decoded = img.decodeImage(compressed);
      expect(decoded, isNotNull);
      expect(decoded!.width, 1600);
      expect(decoded.height, 1200);
      expect(compressed.length, lessThan(png.length));
    });

    test('keeps the original bytes when the image cannot be decoded', () async {
      final garbage = Uint8List.fromList(List<int>.filled(64, 1));
      final result = await PhotoService.compressBytes(garbage);
      expect(result, equals(garbage));
    });
  });
}
