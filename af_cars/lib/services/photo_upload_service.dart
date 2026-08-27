import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_options.dart';
import 'photo_service.dart';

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
    // Compress (again, cheaply) so the object stored in Supabase is always a
    // compact JPEG and uploads stay fast on mobile data.
    final uploadFile = await PhotoService.compressFile(file);
    await bucket.uploadBinary(
      objectPath,
      await uploadFile.readAsBytes(),
      fileOptions: FileOptions(
        contentType: _contentType(uploadFile),
        upsert: true,
      ),
    );
    return bucket.getPublicUrl(objectPath);
  }

  /// Returns a cached local copy of a Supabase Storage photo URL so vehicles
  /// synced from other devices render even when the bucket is private or the
  /// device is offline. The download uses the shared authenticated client,
  /// which works for public and private buckets alike.
  static Future<String?> ensureLocalCopy(String url) async {
    if (!_isConfigured || url.isEmpty) return null;
    final base =
        '${AppSupabaseOptions.projectUrl}/storage/v1/object/public/'
        '${AppSupabaseOptions.storageBucket}/';
    if (!url.startsWith(base)) return null;
    final objectPath = url.substring(base.length);
    if (objectPath.isEmpty) return null;

    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/photo_cache');
      await dir.create(recursive: true);
      final fileName =
          '${_hashPath(objectPath)}${_extensionOf(objectPath)}';
      final file = File('${dir.path}/$fileName');
      if (await file.exists()) return file.path;

      final client = await AppSupabaseOptions.client();
      final bytes = await client.storage
          .from(AppSupabaseOptions.storageBucket)
          .download(objectPath);
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (error) {
      debugPrint('[photo-upload] Authenticated download failed for $url: $error');
      return null;
    }
  }

  /// Human-readable storage health for the Settings screen so the salesman
  /// can see why photos may not be visible on other devices.
  static Future<String> describeStorageHealth() async {
    if (!_isConfigured) return 'Supabase is not configured';
    // Uses a plain HTTP probe instead of initialising the Supabase client so
    // the check stays lightweight (and never spins up auth timers).
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(
        Uri.parse(
          '${AppSupabaseOptions.projectUrl}/storage/v1/bucket/'
          '${AppSupabaseOptions.storageBucket}',
        ),
      );
      request.headers.set('apikey', AppSupabaseOptions.publishableKey);
      request.headers.set(
        'Authorization',
        'Bearer ${AppSupabaseOptions.publishableKey}',
      );
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) {
        return body.contains('"public":true')
            ? '"vehicles" bucket is public - photos visible on every device'
            : '"vehicles" bucket is private - using authenticated photo download';
      }
      if (response.statusCode == 404) {
        return 'Missing "vehicles" storage bucket';
      }
      return 'Storage check failed (HTTP ${response.statusCode})';
    } catch (error) {
      debugPrint('[photo-upload] Storage health check failed: $error');
      return 'Storage check failed (is the Supabase key/URL current?)';
    } finally {
      client.close(force: true);
    }
  }

  static String _hashPath(String objectPath) =>
      sha256.convert(objectPath.codeUnits).toString().substring(0, 24);

  static String _extensionOf(String objectPath) {
    final segments = objectPath.split('/');
    final name = segments.last;
    final dot = name.lastIndexOf('.');
    if (dot == -1) return '.jpg';
    final ext = name.substring(dot).toLowerCase();
    return ext.length > 1 && ext.length <= 5 ? ext : '.jpg';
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
