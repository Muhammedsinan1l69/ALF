import 'package:af_cars/core/utils/formatters.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:af_cars/services/whatsapp_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WhatsAppService', () {
    test('normalizePhone prefixes 91 for 10-digit Indian numbers', () {
      expect(normalizePhone('98765 43210'), '919876543210');
      expect(normalizePhone('+91-9876543210'), '919876543210');
      expect(normalizePhone('447700900123'), '447700900123');
    });

    test('vehicleMessage includes specs and price', () {
      final vehicle = Vehicle(
        brand: 'Hyundai',
        model: 'Creta',
        year: 2021,
        price: 1250000,
        odometerKm: 32000,
        condition: 'Single owner, full service history.',
        showroomLocation: 'Main Showroom',
        fuelType: FuelType.diesel,
        transmission: Transmission.automatic,
      );
      final message = WhatsAppService.vehicleMessage(vehicle);
      expect(message, contains('2021 Hyundai Creta'));
      expect(message, contains('₹'));
      expect(message, contains('Diesel'));
      expect(message, contains('Automatic'));
      expect(message, contains('Single owner'));
    });

    test('shareUri encodes the message payload', () {
      final uri = WhatsAppService.shareUri(
        '9876543210',
        'Hi! *ALF Cars* special offer.',
      );
      expect(uri.host, 'wa.me');
      expect(uri.path, '/919876543210');
      expect(uri.queryParameters['text'], contains('ALF Cars'));
      expect(uri.queryParameters['text'], contains('*'));
    });

    test('timeAgo renders relative timestamps', () {
      final justNow = DateTime.now().subtract(const Duration(seconds: 5));
      expect(timeAgo(justNow), 'just now');

      final twoMinutes = DateTime.now().subtract(const Duration(minutes: 2));
      expect(timeAgo(twoMinutes), '2 min ago');
    });
  });
}
