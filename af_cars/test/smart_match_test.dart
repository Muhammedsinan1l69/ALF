import 'package:af_cars/data/models/lead.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:af_cars/services/smart_match_service.dart';
import 'package:flutter_test/flutter_test.dart';

Vehicle _car({
  String brand = 'Hyundai',
  String model = 'Creta',
  int year = 2021,
  FuelType fuel = FuelType.diesel,
  Transmission transmission = Transmission.automatic,
  double price = 1250000,
  VehicleStatus status = VehicleStatus.available,
}) {
  return Vehicle(
    brand: brand,
    model: model,
    year: year,
    price: price,
    odometerKm: 30000,
    condition: 'Good',
    showroomLocation: 'Showroom',
    fuelType: fuel,
    transmission: transmission,
    status: status,
  );
}

void main() {
  group('SmartMatchService', () {
    final lead = Lead(
      customerName: 'Rahul',
      phone: '9876543210',
      vehicleOfInterest: '2020–2022 Hyundai Creta Diesel Auto',
    );

    test('matches brand, model, year range, fuel and transmission', () {
      final match = _car();
      expect(SmartMatchService.matches(match, lead), isTrue);
    });

    test('rejects wrong fuel', () {
      final petrol = _car(fuel: FuelType.petrol);
      expect(SmartMatchService.matches(petrol, lead), isFalse);
    });

    test('rejects wrong transmission', () {
      final manual = _car(transmission: Transmission.manual);
      expect(SmartMatchService.matches(manual, lead), isFalse);
    });

    test('rejects year outside the range', () {
      final newer = _car(year: 2024);
      final older = _car(year: 2018);
      expect(SmartMatchService.matches(newer, lead), isFalse);
      expect(SmartMatchService.matches(older, lead), isFalse);
    });

    test('rejects price outside lakh range', () {
      final priceLead = Lead(
        customerName: 'Meera',
        phone: '9876500000',
        vehicleOfInterest: 'Toyota Fortuner 10-15 L',
      );
      final cheap = _car(brand: 'Toyota', model: 'Fortuner', price: 600000);
      final expensive =
          _car(brand: 'Toyota', model: 'Fortuner', price: 2200000);
      final inRange =
          _car(brand: 'Toyota', model: 'Fortuner', price: 1200000);
      expect(SmartMatchService.matches(cheap, priceLead), isFalse);
      expect(SmartMatchService.matches(expensive, priceLead), isFalse);
      expect(SmartMatchService.matches(inRange, priceLead), isTrue);
    });

    test('does not match empty interest', () {
      final emptyLead = Lead(
        customerName: 'X',
        phone: '9876543210',
        vehicleOfInterest: '',
      );
      expect(SmartMatchService.matches(_car(), emptyLead), isFalse);
      expect(SmartMatchService.findMatches(emptyLead, [_car()]), isEmpty);
    });

    test('findMatches returns all matching cars', () {
      final cars = [
        _car(), // matches
        _car(brand: 'Tata', model: 'Nexon', fuel: FuelType.petrol), // no
        _car(year: 2020), // matches
      ];
      expect(SmartMatchService.findMatches(lead, cars), hasLength(2));
    });

    test('findMatches excludes booked and sold vehicles', () {
      final cars = [
        _car(), // matches (available)
        _car(year: 2020, status: VehicleStatus.booked),
        _car(year: 2019, status: VehicleStatus.sold),
      ];
      final matches = SmartMatchService.findMatches(lead, cars);
      expect(matches, hasLength(1));
      expect(matches.single.year, 2021);
    });
  });
}
