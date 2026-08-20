import 'package:hive/hive.dart';

import '../models/vehicle.dart';

class VehicleRepository {
  VehicleRepository(this.box);

  final Box box;

  List<Vehicle> getAll() => box.values
      .map((e) => Vehicle.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Vehicle? getById(String id) {
    final raw = box.get(id);
    if (raw == null) return null;
    return Vehicle.fromMap(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> save(Vehicle vehicle) async {
    vehicle.updatedAt = DateTime.now();
    await box.put(vehicle.id, vehicle.toMap());
  }

  Future<void> delete(String id) => box.delete(id);
}
