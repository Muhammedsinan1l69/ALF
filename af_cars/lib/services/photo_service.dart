import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Compresses picked photos and stores them in the app's private documents
/// directory so local storage stays small and the cloud upload carries a
/// compact JPEG instead of the full camera/gallery original.
class PhotoService {
  PhotoService._();

  /// Maximum long edge (pixels) kept after compression.
  static const int defaultMaxDimension = 1600;

  /// JPEG quality (1-100) used when re-encoding.
  static const int defaultQuality = 82;

  /// Files below this size are considered already-compressed and are not
  /// re-encoded (avoids pointless CPU work on repeated uploads).
  static const int skipCompressionBelowBytes = 350 * 1024;

  /// Copies [source] into `<documents>/vehicle_photos` after compressing it
  /// to a JPEG no larger than [maxDimension] on its longest edge. Returns the
  /// path of the stored (compressed) file.
  static Future<String> importPhoto(
    XFile source, {
    String? prefix,
    int maxDimension = defaultMaxDimension,
    int quality = defaultQuality,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/vehicle_photos');
    await dir.create(recursive: true);
    final name =
        '${prefix ?? 'photo'}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final destination = '${dir.path}/$name';

    // Read bytes directly from the XFile. On Android, the picked file can
    // live behind a content URI that File(source.path) cannot open; XFile
    // resolves this correctly on Android, iOS, Windows and the web.
    final sourceBytes = await source.readAsBytes();
    final bytes = await compressBytes(
      sourceBytes,
      maxDimension: maxDimension,
      quality: quality,
    );
    await File(destination).writeAsBytes(bytes, flush: true);
    return destination;
  }

  /// Returns a compressed JPEG copy of [file]. When the source is already a
  /// small JPEG (or cannot be decoded) the original file is returned as-is so
  /// uploads never re-encode unnecessarily.
  static Future<File> compressFile(
    File file, {
    int maxDimension = defaultMaxDimension,
    int quality = defaultQuality,
  }) async {
    if (!await file.exists()) return file;
    final stat = await file.stat();
    if (stat.size <= skipCompressionBelowBytes &&
        file.path.toLowerCase().endsWith('.jpg')) {
      return file;
    }

    final bytes = await file.readAsBytes();
    final compressed = await compressBytes(
      bytes,
      maxDimension: maxDimension,
      quality: quality,
    );
    if (compressed.length >= bytes.length) return file;

    final dot = file.path.lastIndexOf('.');
    final base = dot == -1 ? file.path : file.path.substring(0, dot);
    final target = File('${base}_c.jpg');
    await target.writeAsBytes(compressed, flush: true);
    return target;
  }

  /// Decodes [bytes], scales the image down to [maxDimension] on its longest
  /// edge and re-encodes it as a JPEG at [quality]. Returns the original
  /// bytes when the image cannot be decoded.
  static Future<Uint8List> compressBytes(
    Uint8List bytes, {
    int maxDimension = defaultMaxDimension,
    int quality = defaultQuality,
  }) async {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return bytes;

      var image = decoded;
      final longest = math.max(image.width, image.height);
      if (longest > maxDimension) {
        final scale = maxDimension / longest;
        image = img.copyResize(
          image,
          width: (image.width * scale).round(),
          height: (image.height * scale).round(),
          interpolation: img.Interpolation.average,
        );
      }
      return Uint8List.fromList(
        img.encodeJpg(image, quality: quality),
      );
    } catch (error) {
      // Unsupported format (HEIC on some platforms, corrupt file, etc.) -
      // keep the original bytes so the photo is never lost.
      return bytes;
    }
  }

  static Future<void> deletePhoto(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
