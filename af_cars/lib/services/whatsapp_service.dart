import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/formatters.dart';
import '../data/models/lead.dart';
import '../data/models/vehicle.dart';

class WhatsAppService {
  static String vehicleMessage(Vehicle vehicle, {String? showroomName}) {
    return [
      '*${vehicle.title}*',
      '',
      'Price: ${formatPrice(vehicle.price)}',
      'Fuel: ${vehicle.fuelType.label}  •  Transmission: ${vehicle.transmission.label}',
      'Odometer: ${formatKm(vehicle.odometerKm)}  •  ${vehicle.ownerCount} Owner(s)',
      'Year: ${vehicle.year}',
      '',
      'Condition: ${vehicle.condition.isEmpty ? 'Excellent, fully inspected.' : vehicle.condition}',
      '',
      '📍 ${showroomName ?? 'ALF Cars Showroom'} — ${vehicle.showroomLocation}',
      'Message us to schedule a test drive or get more details!',
    ].join('\n');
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

  static Future<bool> shareVehicle(String phone, Vehicle vehicle,
      {String? showroomName}) async {
    final uri = shareUri(phone, vehicleMessage(vehicle, showroomName: showroomName));
    return _launch(uri);
  }

  static Future<bool> shareLead(Lead lead, {Vehicle? vehicle}) async {
    final uri = shareUri(lead.phone, leadMessage(lead, vehicle: vehicle));
    return _launch(uri);
  }

  static Future<bool> _launch(Uri uri) async {
    if (!await canLaunchUrl(uri)) {
      debugPrint('[whatsapp] Cannot launch ${uri.host}');
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
