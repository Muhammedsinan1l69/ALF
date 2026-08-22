import '../core/utils/formatters.dart';

enum FuelType { petrol, diesel, ev, hybrid, cng }

enum Transmission { manual, automatic, amt }

enum OwnershipType { dealershipOwned, parkAndSale }

enum VehicleStatus { available, onTestDrive, booked, sold }

extension FuelTypeLabel on FuelType {
  String get label => switch (this) {
        FuelType.petrol => 'Petrol',
        FuelType.diesel => 'Diesel',
        FuelType.ev => 'EV',
        FuelType.hybrid => 'Hybrid',
        FuelType.cng => 'CNG',
      };
}

extension TransmissionLabel on Transmission {
  String get label => switch (this) {
        Transmission.manual => 'Manual',
        Transmission.automatic => 'Automatic',
        Transmission.amt => 'AMT',
      };
}

extension OwnershipTypeLabel on OwnershipType {
  String get label => switch (this) {
        OwnershipType.dealershipOwned => 'Dealership Owned',
        OwnershipType.parkAndSale => 'Park & Sale (Consignment)',
      };
}

extension VehicleStatusLabel on VehicleStatus {
  String get label => switch (this) {
        VehicleStatus.available => 'Available',
        VehicleStatus.onTestDrive => 'On Test Drive',
        VehicleStatus.booked => 'Booked',
        VehicleStatus.sold => 'Sold',
      };
}

/// Immutable view-model used by the UI layer and mock seed data.
class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.fuelType,
    required this.transmission,
    required this.kmDriven,
    required this.price,
    required this.status,
    required this.ownershipType,
    this.photos = const [],
    required this.showroomLocation,
    this.regNumber = '',
    this.notes = '',
  });

  final String id;
  final String make;
  final String model;
  final int year;
  final FuelType fuelType;
  final Transmission transmission;
  final int kmDriven;
  final double price;
  final VehicleStatus status;
  final OwnershipType ownershipType;
  final List<String> photos;
  final String showroomLocation;
  final String regNumber;
  final String notes;

  String get title => '$year $make $model';

  String get formattedPrice => formatPrice(price);

  String get formattedKm => formatKm(kmDriven);

  String get specs => '$year • ${fuelType.label} • ${transmission.label}';

  VehicleModel copyWith({
    String? id,
    String? make,
    String? model,
    int? year,
    FuelType? fuelType,
    Transmission? transmission,
    int? kmDriven,
    double? price,
    VehicleStatus? status,
    OwnershipType? ownershipType,
    List<String>? photos,
    String? showroomLocation,
    String? regNumber,
    String? notes,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      fuelType: fuelType ?? this.fuelType,
      transmission: transmission ?? this.transmission,
      kmDriven: kmDriven ?? this.kmDriven,
      price: price ?? this.price,
      status: status ?? this.status,
      ownershipType: ownershipType ?? this.ownershipType,
      photos: photos ?? this.photos,
      showroomLocation: showroomLocation ?? this.showroomLocation,
      regNumber: regNumber ?? this.regNumber,
      notes: notes ?? this.notes,
    );
  }
}
