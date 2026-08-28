import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/formatters.dart';
import '../data/models/lead.dart';
import '../data/models/vehicle.dart';
import 'photo_upload_service.dart';

/// The two WhatsApp apps a salesman can share a vehicle through.
enum WhatsAppApp { whatsApp, whatsAppBusiness }

class WhatsAppService {
  WhatsAppService._();

  static const MethodChannel _whatsappChannel = MethodChannel(
    'com.afcars.af_cars/whatsapp',
  );

  /// Builds the vehicle details message with every spec on its own line so
  /// the WhatsApp preview reads cleanly (km, year, fuel, etc. each on a
  /// separate line).
  static String vehicleMessage(Vehicle vehicle, {String? showroomName}) {
    final lines = <String>[
      '*${vehicle.title}*',
      '',
      'Price: ${formatPrice(vehicle.price)}',
      'Year: ${vehicle.year}',
      'Odometer: ${formatKm(vehicle.odometerKm)}',
      'Fuel Type: ${vehicle.fuelType.label}',
      'Transmission: ${vehicle.transmission.label}',
      'Owners: ${vehicle.ownerCount} Owner${vehicle.ownerCount > 1 ? 's' : ''}',
      if (vehicle.registration.isNotEmpty)
        'Registration: ${vehicle.registration}',
      'Location: ${vehicle.showroomLocation}',
      '',
      'Condition: ${vehicle.condition.isEmpty ? 'Excellent, fully inspected.' : vehicle.condition}',
      '',
      '\uD83D\uDCCD ${showroomName ?? 'ALF Cars Showroom'} \u2014 ${vehicle.showroomLocation}',
      'Message us to schedule a test drive or get more details!',
    ];
    return lines.join('\n');
  }

  static String leadMessage(
    Lead lead, {
    Vehicle? vehicle,
    String? showroomName,
  }) {
    if (vehicle != null) {
      return [
        'Hi ${lead.customerName},',
        '',
        'Great news! We have a car that matches your interest:',
        '',
        vehicleMessage(vehicle, showroomName: showroomName),
        '',
        'We look forward to hearing from you!',
      ].join('\n');
    }
    return [
      'Hi ${lead.customerName},',
      '',
      'Thank you for reaching out to ALF Cars about: *${lead.vehicleOfInterest}*.',
      '',
      'We will get back to you shortly with matching options. Feel free to reply here anytime!',
    ].join('\n');
  }

  static Uri shareUri(String phone, String message) {
    return Uri.parse(
      'https://wa.me/${normalizePhone(phone)}?text=${Uri.encodeComponent(message)}',
    );
  }

  /// Resolves the photo that should be attached: the local compressed copy
  /// when it exists, otherwise the cloud URL downloaded to a temporary file.
  /// Returns null when no photo is available.
  static Future<String?> resolvePhotoPath({
    String? photoPath,
    String? photoUrl,
  }) async {
    final path = photoPath?.trim() ?? '';
    if (path.isNotEmpty && !path.startsWith('http') && File(path).existsSync()) {
      return path;
    }

    final url = path.startsWith('http')
        ? path
        : (photoUrl?.trim().isNotEmpty ?? false) ? photoUrl!.trim() : '';
    if (url.isEmpty) return null;

    // Supabase Storage URLs are downloaded through the authenticated client
    // (works for public and private buckets) and cached on disk.
    final authenticatedCopy = await PhotoUploadService.ensureLocalCopy(url);
    if (authenticatedCopy != null) return authenticatedCopy;

    try {
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/whatsapp_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 20);
      try {
        final request = await client.getUrl(Uri.parse(url));
        final response = await request.close();
        if (response.statusCode != 200) return null;
        final bytes = await consolidateHttpClientResponseBytes(response);
        if (bytes.isEmpty) return null;
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      } finally {
        client.close(force: true);
      }
    } catch (error) {
      debugPrint('[whatsapp] Photo download failed: $error');
      return null;
    }
  }

  /// Sends [message] (with the photo attached when available) to the chosen
  /// WhatsApp app. On Android a native ACTION_SEND intent targets the exact
  /// app (WhatsApp or WhatsApp Business) and includes the image. It never
  /// opens a browser on Android: if the target app is not installed the call
  /// returns false so the UI can tell the user. On other platforms (desktop
  /// testing) the wa.me deep link is used as a fallback.
  static Future<bool> sendMessage(
    String phone,
    String message, {
    String? photoPath,
    String? photoUrl,
    WhatsAppApp app = WhatsAppApp.whatsApp,
  }) async {
    final resolvedPhoto = await resolvePhotoPath(
      photoPath: photoPath,
      photoUrl: photoUrl,
    );

    if (Platform.isAndroid) {
      try {
        final package = app == WhatsAppApp.whatsAppBusiness
            ? 'com.whatsapp.w4b'
            : 'com.whatsapp';
        final ok = await _whatsappChannel.invokeMethod<bool>(
          'shareToWhatsApp',
          <String, dynamic>{
            'message': message,
            'photoPath': resolvedPhoto,
            'package': package,
          },
        );
        if (ok ?? false) return true;
      } catch (error) {
        debugPrint('[whatsapp] Native share failed: $error');
      }
      return false;
    }

    return _launch(shareUri(phone, message));
  }

  static Future<bool> shareVehicle(String phone, Vehicle vehicle,
      {String? showroomName}) async {
    final message = vehicleMessage(vehicle, showroomName: showroomName);
    final photo = vehicle.photos.firstOrNull;
    return sendMessage(
      phone,
      message,
      photoPath: photo,
      photoUrl: (photo?.startsWith('http') ?? false) ? photo : null,
    );
  }

  static Future<bool> shareLead(Lead lead, {Vehicle? vehicle}) async {
    final message = leadMessage(lead, vehicle: vehicle);
    if (vehicle != null) {
      final photo = vehicle.photos.firstOrNull;
      return sendMessage(
        lead.phone,
        message,
        photoPath: photo,
        photoUrl: (photo?.startsWith('http') ?? false) ? photo : null,
      );
    }
    return sendMessage(lead.phone, message);
  }

  static Future<bool> _launch(Uri uri) async {
    if (!await canLaunchUrl(uri)) {
      debugPrint('[whatsapp] Cannot launch ${uri.host}');
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
