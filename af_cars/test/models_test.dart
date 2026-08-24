import 'package:af_cars/data/models/lead.dart';
import 'package:af_cars/data/models/test_drive.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:flutter_test/flutter_test.dart';

// ALF Cars model tests
void main() {
  group('Vehicle', () {
    test('toMap/fromMap round-trips every field', () {
      final vehicle = Vehicle(
        id: 'veh-test-1',
        brand: 'Hyundai',
        model: 'Creta',
        year: 2021,
        price: 1250000,
        odometerKm: 32000,
        condition: 'Single owner, full service history.',
        showroomLocation: 'Main Showroom',
        registration: 'DL 10 AB 1234',
        fuelType: FuelType.diesel,
        transmission: Transmission.automatic,
        ownerCount: 1,
        ownershipType: OwnershipType.parkAndSale,
        status: VehicleStatus.onTestDrive,
        photos: const ['/photos/a.jpg', '/photos/b.jpg'],
        createdAt: DateTime(2026, 8, 1, 10, 30),
        updatedAt: DateTime(2026, 8, 2, 11, 45),
        isDirty: true,
      );

      final restored = Vehicle.fromMap(vehicle.toMap());

      expect(restored.id, vehicle.id);
      expect(restored.brand, 'Hyundai');
      expect(restored.model, 'Creta');
      expect(restored.year, 2021);
      expect(restored.price, 1250000);
      expect(restored.odometerKm, 32000);
      expect(restored.condition, contains('Single owner'));
      expect(restored.showroomLocation, 'Main Showroom');
      expect(restored.registration, 'DL 10 AB 1234');
      expect(restored.fuelType, FuelType.diesel);
      expect(restored.transmission, Transmission.automatic);
      expect(restored.ownerCount, 1);
      expect(restored.ownershipType, OwnershipType.parkAndSale);
      expect(restored.status, VehicleStatus.onTestDrive);
      expect(restored.photos, hasLength(2));
      expect(restored.createdAt, DateTime(2026, 8, 1, 10, 30));
      expect(restored.updatedAt, DateTime(2026, 8, 2, 11, 45));
      expect(restored.isDirty, isTrue);
    });

    test('fromMap tolerates missing/new fields (schema migration)', () {
      final restored = Vehicle.fromMap(const {'brand': 'Tata', 'model': 'Nexon'});
      expect(restored.brand, 'Tata');
      expect(restored.model, 'Nexon');
      expect(restored.fuelType, FuelType.petrol);
      expect(restored.ownershipType, OwnershipType.owned);
      expect(restored.status, VehicleStatus.available);
      expect(restored.photos, isEmpty);
      expect(restored.id, isNotEmpty);
    });

    test('labels are human friendly', () {
      expect(FuelType.ev.label, 'EV');
      expect(Transmission.amt.label, 'AMT');
      expect(OwnershipType.parkAndSale.label, contains('Park & Sale'));
      expect(VehicleStatus.onTestDrive.label, 'On Test Drive');
      expect(VehicleStatus.booked.label, 'Booked');
      expect(VehicleStatus.sold.label, 'Sold');
    });
  });

  group('Lead', () {
    test('budget range round-trips', () {
      final lead = Lead(
        customerName: 'Sana',
        phone: '9876501234',
        vehicleOfInterest: 'Creta',
        budgetMin: 800000,
        budgetMax: 1500000,
      );
      final restored = Lead.fromMap(lead.toMap());
      expect(restored.budgetMin, 800000);
      expect(restored.budgetMax, 1500000);
      expect(restored.hasBudget, isTrue);
    });

    test('toMap/fromMap round-trips', () {
      final lead = Lead(
        id: 'lead-test-1',
        customerName: 'Rahul Kumar',
        phone: '9876543210',
        location: 'Kochi',
        vehicleOfInterest: '2020–2022 Hyundai Creta Diesel Auto',
        referralSource: ReferralSource.socialMedia,
        status: LeadStatus.contacted,
        notes: 'Prefers automatic only.',
      );
      final restored = Lead.fromMap(lead.toMap());
      expect(restored.customerName, 'Rahul Kumar');
      expect(restored.phone, '9876543210');
      expect(restored.referralSource, ReferralSource.socialMedia);
      expect(restored.status, LeadStatus.contacted);
      expect(restored.notes, contains('automatic'));
      expect(restored.createdAt.millisecondsSinceEpoch,
          lead.createdAt.millisecondsSinceEpoch);
    });
  });

  group('TestDrive', () {
    test('toMap/fromMap round-trips and computes duration', () {
      final drive = TestDrive(
        id: 'td-test-1',
        vehicleId: 'veh-1',
        vehicleTitle: '2021 Hyundai Creta',
        salesmanName: 'Arun',
        mileageOut: 32000,
        timeOut: DateTime(2026, 8, 17, 10, 0),
      );
      final restored = TestDrive.fromMap(drive.toMap());
      expect(restored.vehicleId, 'veh-1');
      expect(restored.salesmanName, 'Arun');
      expect(restored.status, TestDriveStatus.active);
      expect(restored.durationLabel, isNotEmpty);
    });
  });
}
