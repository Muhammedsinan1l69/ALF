import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_options.dart';

/// Uploads vehicle photos to Supabase Storage so WhatsApp shares (and other
/// devices) can use the canonical cloud copy instead of a device-local file.
///
/// Photos are stored in the public `vehicles` bucket under
/// `<vehicleId>/<name>` and the returned public URLs are kept aligned (by
/// index) with the vehicle's local photo list.
///
/// Uploads use the shared Supabase client (anonymous staff session) and work
/// identically on Windows, Android, iOS and the web.
class PhotoUploadService {
  PhotoUploadService._();

  static bool get _isConfigured => AppSupabaseOptions.isConfigured;

  /// Uploads every local photo that does not already have a cloud URL at the
  /// same index and returns the full URL list (same length/order as
  /// [localPhotos]). Entries that are not real local files (for example a
  /// seeded sample URL) keep their existing URL or stay empty.
  ///
  /// Uploads are best-effort: a failure leaves that index empty (or keeps the
  /// existing URL) and never throws, so the app stays offline-first.
  static Future<List<String>> ensureUploaded({
    required String vehicleId,
    required List<String> localPhotos,
    required List<String> existingUrls,
  }) async {
    if (localPhotos.isEmpty) return const [];
    if (!_isConfigured) return List.of(existingUrls);

    final urls = <String>[];
    for (var i = 0; i < localPhotos.length; i++) {
      final localPath = localPhotos[i];
      final existing = i < existingUrls.length ? existingUrls[i] : '';
      final file = File(localPath);
      if (!file.existsSync()) {
        // Remote/sample photo (e.g. an https URL) - nothing to upload.
        urls.add(existing);
        continue;
      }
      try {
        final url = await _uploadOne(vehicleId: vehicleId, file: file);
        urls.add(url);
        debugPrint('[photo-upload] Uploaded -> $url');
      } catch (error) {
        debugPrint('[photo-upload] Upload failed for $localPath: $error');
        urls.add(existing);
      }
    }
    return urls;
  }

  static Future<String> _uploadOne({
    required String vehicleId,
    required File file,
  }) async {
    final client = await AppSupabaseOptions.client();
    final bucket = client.storage.from(AppSupabaseOptions.storageBucket);
    final objectPath = '$vehicleId/${_storageName(file)}';
    await bucket.uploadBinary(
      objectPath,
      await file.readAsBytes(),
      fileOptions: FileOptions(contentType: _contentType(file)),
    );
    return bucket.getPublicUrl(objectPath);
  }

  static String _contentType(File file) {
    final name = file.uri.pathSegments.last.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    if (name.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  /// Storage file name keeps a readable original name while staying unique
  /// enough to overwrite on re-uploads.
  static String _storageName(File file) {
    final base = file.uri.pathSegments.last;
    final safe = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '${DateTime.now().millisecondsSinceEpoch}_$safe';
  }
}
