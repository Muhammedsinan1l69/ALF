import 'package:hive/hive.dart';

import '../models/test_drive.dart';

class TestDriveRepository {
  TestDriveRepository(this.box);

  final Box box;

  List<TestDrive> getAll() => box.values
      .map((e) => TestDrive.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> save(TestDrive entry) => box.put(entry.id, entry.toMap());
}
