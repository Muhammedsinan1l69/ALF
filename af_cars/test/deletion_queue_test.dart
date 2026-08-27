import 'dart:io';
import 'dart:typed_data';

import 'package:af_cars/data/db/app_database.dart';
import 'package:af_cars/data/models/lead.dart';
import 'package:af_cars/data/models/vehicle.dart';
import 'package:af_cars/data/repositories/deletion_repository.dart';
import 'package:af_cars/services/sync_service.dart';
import 'package:af_cars/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late AppDatabase db;
  late AppState state;

  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('afcars_delete');
    Hive.init(tempDir.path);
    db = AppDatabase();
    await db.init(
      encryptionKey: Uint8List.fromList(List.generate(32, (i) => i)),
      initFlutter: false,
    );
    state = AppState(db: db, syncService: const LocalSyncService());
    state.load();
  });

  tearDownAll(() async {
    await db.close();
  });

  test('deleting a lead removes it locally and queues the cloud delete', () async {
    final lead = Lead(
      customerName: 'Rahul',
      phone: '9876543210',
      vehicleOfInterest: 'Hyundai Creta',
    );
    state.addLead(lead);
    expect(state.leadById(lead.id), isNotNull);

    await state.deleteLead(lead.id);

    expect(state.leadById(lead.id), isNull);
    expect(DeletionRepository(db.deletions).contains('leads:${lead.id}'), isTrue);
  });

  test('deleting a vehicle queues the cloud delete', () async {
    final vehicle = Vehicle(
      brand: 'Hyundai',
      model: 'Verna',
      year: 2022,
      price: 1100000,
      odometerKm: 15000,
      condition: 'Excellent',
      showroomLocation: 'Kakkanad',
    );
    state.addVehicle(vehicle);
    expect(state.vehicleById(vehicle.id), isNotNull);

    await state.deleteVehicle(vehicle.id);

    expect(state.vehicleById(vehicle.id), isNull);
    expect(
      DeletionRepository(db.deletions).contains('vehicles:${vehicle.id}'),
      isTrue,
    );
  });

  test('deletion queue survives a repository re-open', () async {
    final repo = DeletionRepository(db.deletions);
    await repo.add('leads:abc123');

    final reopened = DeletionRepository(db.deletions);
    expect(reopened.contains('leads:abc123'), isTrue);

    await reopened.remove('leads:abc123');
    expect(reopened.contains('leads:abc123'), isFalse);
  });
}
