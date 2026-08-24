import '../../core/utils/ids.dart';

enum FuelType { petrol, diesel, ev, hybrid, cng }

enum Transmission { manual, automatic, amt }

enum OwnershipType { owned, parkAndSale }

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
        OwnershipType.owned => 'Dealership Owned',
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

FuelType fuelTypeFromName(String? name) => FuelType.values.firstWhere(
      (e) => e.name == name,
      orElse: () => FuelType.petrol,
    );

Transmission transmissionFromName(String? name) =>
    Transmission.values.firstWhere(
      (e) => e.name == name,
      orElse: () => Transmission.manual,
    );

OwnershipType ownershipTypeFromName(String? name) =>
    OwnershipType.values.firstWhere(
      (e) => e.name == name,
      orElse: () => OwnershipType.owned,
    );

VehicleStatus vehicleStatusFromName(String? name) =>
    VehicleStatus.values.firstWhere(
      (e) => e.name == name,
      orElse: () => VehicleStatus.available,
    );

class Vehicle {
  Vehicle({
    String? id,
    required this.brand,
    required this.model,
    required this.year,
    required this.price,
    required this.odometerKm,
    required this.condition,
    required this.showroomLocation,
    this.registration = '',
    this.fuelType = FuelType.petrol,
    this.transmission = Transmission.manual,
    this.ownerCount = 1,
    this.ownershipType = OwnershipType.owned,
    this.status = VehicleStatus.available,
    List<String>? photos,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDirty = true,
  })  : id = id ?? generateId('veh'),
        photos = photos ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  String brand;
  String model;
  int year;
  double price;
  int odometerKm;
  String condition;
  String showroomLocation;
  String registration;
  FuelType fuelType;
  Transmission transmission;
  int ownerCount;
  OwnershipType ownershipType;
  VehicleStatus status;
  List<String> photos;
  final DateTime createdAt;
  DateTime updatedAt;
  bool isDirty;

  String get title => '$year $brand $model';

  /// "BMW X5" style name; falls back to the full title when model is blank.
  String get name {
    final name = '$brand $model'.trim();
    return name.isEmpty ? title : name;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'brand': brand,
        'model': model,
        'year': year,
        'price': price,
        'odometerKm': odometerKm,
        'condition': condition,
        'showroomLocation': showroomLocation,
        'registration': registration,
        'fuelType': fuelType.name,
        'transmission': transmission.name,
        'ownerCount': ownerCount,
        'ownershipType': ownershipType.name,
        'status': status.name,
        'photos': photos,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'isDirty': isDirty,
      };

  factory Vehicle.fromMap(Map<String, dynamic> map) => Vehicle(
        id: map['id'] as String?,
        brand: map['brand'] as String? ?? 'Unknown',
        model: map['model'] as String? ?? '',
        year: map['year'] as int? ?? DateTime.now().year,
        price: (map['price'] as num?)?.toDouble() ?? 0,
        odometerKm: map['odometerKm'] as int? ?? 0,
        condition: map['condition'] as String? ?? '',
        showroomLocation: map['showroomLocation'] as String? ?? 'Showroom',
        registration: map['registration'] as String? ?? '',
        fuelType: fuelTypeFromName(map['fuelType'] as String?),
        transmission: transmissionFromName(map['transmission'] as String?),
        ownerCount: map['ownerCount'] as int? ?? 1,
        ownershipType: ownershipTypeFromName(map['ownershipType'] as String?),
        status: vehicleStatusFromName(map['status'] as String?),
        photos: (map['photos'] as List?)?.cast<String>() ?? [],
        createdAt: _dateFromMillis(map['createdAt'] as int?),
        updatedAt: _dateFromMillis(map['updatedAt'] as int?),
        isDirty: map['isDirty'] as bool? ?? true,
      );

  static DateTime _dateFromMillis(int? millis) =>
      millis == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(millis);
}
