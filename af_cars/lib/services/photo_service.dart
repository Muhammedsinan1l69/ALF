import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Copies picked photos into the app's private documents directory so the
/// local cache remains self-contained (and ready for cloud upload in
/// Phase 2).
class PhotoService {
  static Future<String> importPhoto(XFile source, {String? prefix}) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/vehicle_photos');
    await dir.create(recursive: true);
    final extension = source.path.contains('.')
        ? source.path.substring(source.path.lastIndexOf('.'))
        : '.jpg';
    final name =
        '${prefix ?? 'photo'}_${DateTime.now().millisecondsSinceEpoch}$extension';
    final destination = '${dir.path}/$name';
    await File(source.path).copy(destination);
    return destination;
  }

  static Future<void> deletePhoto(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
