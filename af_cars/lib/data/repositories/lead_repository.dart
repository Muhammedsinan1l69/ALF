import 'package:hive/hive.dart';

import '../models/lead.dart';

class LeadRepository {
  LeadRepository(this.box);

  final Box box;

  List<Lead> getAll() => box.values
      .map((e) => Lead.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();

  Future<void> save(Lead lead) async {
    lead.updatedAt = DateTime.now();
    await box.put(lead.id, lead.toMap());
  }

  Future<void> delete(String id) => box.delete(id);
}
