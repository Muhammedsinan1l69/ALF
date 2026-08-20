import 'package:flutter/foundation.dart';

/// Sync contract. Phase 1 runs fully offline with [LocalSyncService];
/// Phase 2 replaces it with a Firebase-backed implementation that pushes
/// dirty records and applies real-time cloud updates.
abstract interface class SyncService {
  Future<void> pushPending();
  Future<void> pull();
  Future<void> listenToRemote();
}

class LocalSyncService implements SyncService {
  const LocalSyncService();

  @override
  Future<void> pushPending() async {
    debugPrint('[sync] Phase 2: pushing dirty records to Firebase.');
  }

  @override
  Future<void> pull() async {}

  @override
  Future<void> listenToRemote() async {}
}
