import 'package:hive/hive.dart';

/// Persists ids of records that were deleted locally but still need to be
/// removed from the cloud. Keys use the form `<collection>:<id>` so the
/// sync service knows which Postgres row to delete.
///
/// The queue lives in an encrypted Hive box, so a delete survives app
/// restarts and is applied to Supabase the next time sync runs - even when
/// the delete happened while the device was offline.
class DeletionRepository {
  DeletionRepository(this.box);

  final Box box;

  static const String _queueKey = 'pending_deletes';

  List<String> getAll() =>
      (box.get(_queueKey) as List?)?.cast<String>() ?? <String>[];

  bool contains(String key) => getAll().contains(key);

  Future<void> add(String key) async {
    final current = getAll();
    if (current.contains(key)) return;
    current.add(key);
    await box.put(_queueKey, current);
  }

  Future<void> remove(String key) async {
    final current = getAll()..remove(key);
    await box.put(_queueKey, current);
  }

  /// Removes every pending deletion (used when all were synced).
  Future<void> clear() => box.delete(_queueKey);
}
