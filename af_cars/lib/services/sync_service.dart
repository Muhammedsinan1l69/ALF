import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_options.dart';
import '../data/models/lead.dart';
import '../data/models/test_drive.dart';
import '../data/models/vehicle.dart';
import '../data/repositories/deletion_repository.dart';
import '../data/repositories/lead_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/test_drive_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import 'photo_upload_service.dart';

enum SyncConnectionStatus { localOnly, connecting, connected, error }

class SyncStatus {
  const SyncStatus({
    this.status = SyncConnectionStatus.localOnly,
    this.lastSyncedAt,
    this.error,
    this.pendingCount = 0,
  });

  final SyncConnectionStatus status;
  final DateTime? lastSyncedAt;
  final String? error;
  final int pendingCount;

  SyncStatus copyWith({
    SyncConnectionStatus? status,
    DateTime? lastSyncedAt,
    String? error,
    int? pendingCount,
  }) {
    return SyncStatus(
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: error ?? this.error,
      pendingCount: pendingCount ?? this.pendingCount,
    );
  }
}

/// Sync contract used by [AppState].
///
/// [LocalSyncService] keeps the app fully offline (Hive only).
/// [SupabaseSyncService] pushes local changes to PostgreSQL, subscribes to
/// Supabase Realtime updates, and keeps the admin phone + PIN shared across
/// devices.
abstract interface class SyncService {
  Future<void> start({
    required VehicleRepository vehicles,
    required LeadRepository leads,
    required TestDriveRepository testDrives,
    required SettingsRepository settings,
    required DeletionRepository deletions,
    required VoidCallback onDataChanged,
    required ValueChanged<SyncStatus> onStatusChanged,
  });

  Future<void> pushPending();

  Future<void> pull();

  Future<void> dispose();
}

class LocalSyncService implements SyncService {
  const LocalSyncService();

  @override
  Future<void> start({
    required VehicleRepository vehicles,
    required LeadRepository leads,
    required TestDriveRepository testDrives,
    required SettingsRepository settings,
    required DeletionRepository deletions,
    required VoidCallback onDataChanged,
    required ValueChanged<SyncStatus> onStatusChanged,
  }) async {}

  @override
  Future<void> pushPending() async {}

  @override
  Future<void> pull() async {}

  @override
  Future<void> dispose() async {}
}

/// Supabase (PostgreSQL + Realtime) sync for AF Cars.
///
/// The app still works when Supabase is not configured or the device is
/// offline: everything is written to the local Hive database first and sync
/// happens opportunistically.
class SupabaseSyncService implements SyncService {
  SupabaseSyncService();

  static const String _settingsId = 'app';

  VehicleRepository? _vehicles;
  LeadRepository? _leads;
  TestDriveRepository? _testDrives;
  SettingsRepository? _settings;
  DeletionRepository? _deletions;
  VoidCallback? _onDataChanged;
  ValueChanged<SyncStatus>? _onStatusChanged;

  SupabaseClient? _client;
  StreamSubscription<List<Map<String, dynamic>>>? _vehiclesSub;
  StreamSubscription<List<Map<String, dynamic>>>? _leadsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _testDrivesSub;
  StreamSubscription<List<Map<String, dynamic>>>? _settingsSub;
  bool _disposed = false;
  bool _listening = false;
  DateTime? _lastSyncedAt;

  bool get isConfigured => AppSupabaseOptions.isConfigured;

  @override
  Future<void> start({
    required VehicleRepository vehicles,
    required LeadRepository leads,
    required TestDriveRepository testDrives,
    required SettingsRepository settings,
    required DeletionRepository deletions,
    required VoidCallback onDataChanged,
    required ValueChanged<SyncStatus> onStatusChanged,
  }) async {
    _vehicles = vehicles;
    _leads = leads;
    _testDrives = testDrives;
    _settings = settings;
    _deletions = deletions;
    _onDataChanged = onDataChanged;
    _onStatusChanged = onStatusChanged;

    if (!isConfigured) {
      debugPrint('[sync] Supabase not configured - running local-only.');
      _emit(
        const SyncStatus(
          status: SyncConnectionStatus.localOnly,
          error: 'Supabase not configured yet.',
        ),
      );
      return;
    }

    await _connect();
  }

  Future<void> _connect() async {
    _emit(const SyncStatus(status: SyncConnectionStatus.connecting));
    try {
      final client = await AppSupabaseOptions.client();
      _client = client;
      // Anonymous auth keeps every staff device signed in so Supabase RLS
      // policies treat them as authenticated users.
      if (client.auth.currentSession == null) {
        await client.auth.signInAnonymously();
      }

      await _syncSettings();
      await pushPending();
      await pull();
      _listen();
      _markSynced();
    } catch (error, stack) {
      debugPrint('[sync] Supabase connection failed: $error');
      debugPrintStack(stackTrace: stack);
      _emit(
        SyncStatus(
          status: SyncConnectionStatus.error,
          error: '$error',
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // Settings (shared admin phone + PIN)
  // ---------------------------------------------------------------------

  Future<void> _syncSettings() async {
    final settings = _settings;
    final client = _client;
    if (settings == null || client == null) return;
    final rows = await client
        .from('settings')
        .select()
        .eq('id', _settingsId)
        .limit(1);
    if (rows.isNotEmpty) {
      await _applySettings(_toModelMap(rows.first));
    } else if (settings.hasPin ||
        (settings.adminPhone?.isNotEmpty ?? false)) {
      // First device seeds the cloud so every other device picks it up.
      await _upsertSettings(settings);
    }
  }

  Future<void> _applySettings(Map<String, dynamic> data) async {
    final settings = _settings;
    if (settings == null) return;
    final pinRecord = data['pinRecord'];
    if (pinRecord is Map) {
      await settings.setPinRecord(Map<String, dynamic>.from(pinRecord));
    }
    final phone = data['adminPhone'];
    if (phone is String && phone.isNotEmpty) {
      await settings.setAdminPhone(phone);
    }
    final showroom = data['showroomName'];
    if (showroom is String && showroom.isNotEmpty) {
      await settings.setShowroomName(showroom);
    }
  }

  Map<String, dynamic> _settingsMap(SettingsRepository settings) {
    final data = <String, dynamic>{
      'showroomName': settings.showroomName,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    // Only push values that actually exist locally so an empty device never
    // overwrites the shared admin phone/PIN in the cloud.
    if (settings.adminPhone?.isNotEmpty ?? false) {
      data['adminPhone'] = settings.adminPhone;
    }
    final pin = settings.pinRecord;
    if (pin != null && pin.isNotEmpty) {
      data['pinRecord'] = pin;
    }
    return data;
  }

  Future<void> _upsertSettings(SettingsRepository settings) async {
    final client = _client;
    if (client == null) return;
    final row = _settingsMap(settings)..['id'] = _settingsId;
    await client.from('settings').upsert(_toDbMap(row), onConflict: 'id');
  }

  // ---------------------------------------------------------------------
  // Push / pull
  // ---------------------------------------------------------------------

  @override
  Future<void> pushPending() async {
    final client = _client;
    final vehicles = _vehicles;
    final leads = _leads;
    final testDrives = _testDrives;
    final settings = _settings;
    final deletions = _deletions;
    if (client == null ||
        vehicles == null ||
        leads == null ||
        testDrives == null ||
        settings == null) {
      return;
    }
    try {
      // 1) Apply queued cloud deletes first so a pull cannot resurrect them.
      if (deletions != null) {
        for (final key in List.of(deletions.getAll())) {
          final parts = key.split(':');
          if (parts.length != 2) continue;
          final table = switch (parts[0]) {
            'vehicles' => 'vehicles',
            'leads' => 'leads',
            'testDrives' => 'test_drives',
            _ => null,
          };
          if (table == null) continue;
          try {
            await client.from(table).delete().eq('id', parts[1]);
            await deletions.remove(key);
          } catch (error) {
            debugPrint('[sync] Delete failed for $key: $error');
          }
        }
      }

      // 2) Upsert dirty local rows, plus any row that still has photos stored
      // as local file paths. The latter are legacy rows (or previously failed
      // uploads): their photos are uploaded now so every device can see them,
      // without waiting for the vehicle to be edited again.
      for (final vehicle in vehicles.getAll().where(
        (v) =>
            v.isDirty ||
            v.photos.any(
              (p) =>
                  p.isNotEmpty &&
                  !p.startsWith('http') &&
                  File(p).existsSync(),
            ),
      )) {
        // Upload any photos that are still local files to Supabase Storage
        // first, then store the public URLs in the row so every device can
        // see them. Indexes that fail keep their local path and the vehicle
        // stays dirty so the upload retries on the next sync.
        final localPhotoPaths = List<String>.of(vehicle.photos);
        final uploadedPhotos = await PhotoUploadService.ensureUploaded(
          vehicleId: vehicle.id,
          localPhotos: vehicle.photos,
          existingUrls: vehicle.photos,
        );
        final stillLocal = uploadedPhotos.any(
          (p) => p.isNotEmpty && !p.startsWith('http') && File(p).existsSync(),
        );
        final clean = vehicle..isDirty = stillLocal;
        if (uploadedPhotos.isNotEmpty) clean.photos = uploadedPhotos;
        await client.from('vehicles').upsert(
              _toDbMap(clean.toMap()),
              onConflict: 'id',
            );
        // Restore the compressed local copies on this device so the inventory
        // renders instantly and works offline. The cloud row keeps the public
        // URLs, which is what every other device uses.
        if (uploadedPhotos.isNotEmpty) clean.photos = localPhotoPaths;
        await vehicles.save(clean);
      }
      for (final lead in leads.getAll().where((l) => l.isDirty)) {
        final clean = lead..isDirty = false;
        await client.from('leads').upsert(
              _toDbMap(clean.toMap()),
              onConflict: 'id',
            );
        await leads.save(clean);
      }
      for (final drive in testDrives.getAll().where((t) => t.isDirty)) {
        final clean = drive..isDirty = false;
        await client.from('test_drives').upsert(
              _toDbMap(clean.toMap()),
              onConflict: 'id',
            );
        await testDrives.save(clean);
      }

      await _upsertSettings(settings);
      _markSynced();
      _onDataChanged?.call();
    } catch (error, stack) {
      debugPrint('[sync] Push failed: $error');
      debugPrintStack(stackTrace: stack);
      _emit(
        SyncStatus(
          status: SyncConnectionStatus.error,
          error: '$error',
          lastSyncedAt: _lastSyncedAt,
        ),
      );
    }
  }

  @override
  Future<void> pull() async {
    final client = _client;
    if (client == null) return;
    try {
      final vehicleRows = await client.from('vehicles').select();
      final vehicleIds = <String>{};
      for (final row in vehicleRows) {
        final data = _toModelMap(row);
        vehicleIds.add(data['id'] as String);
        await _applyVehicle(data);
      }
      await _reconcileVehicles(vehicleIds);

      final leadRows = await client.from('leads').select();
      final leadIds = <String>{};
      for (final row in leadRows) {
        final data = _toModelMap(row);
        leadIds.add(data['id'] as String);
        await _applyLead(data);
      }
      await _reconcileLeads(leadIds);

      final driveRows = await client.from('test_drives').select();
      for (final row in driveRows) {
        await _applyTestDrive(_toModelMap(row));
      }

      final settingsRows = await client
          .from('settings')
          .select()
          .eq('id', _settingsId)
          .limit(1);
      if (settingsRows.isNotEmpty) {
        await _applySettings(_toModelMap(settingsRows.first));
      }
      _markSynced();
      _onDataChanged?.call();
    } catch (error, stack) {
      debugPrint('[sync] Pull failed: $error');
      debugPrintStack(stackTrace: stack);
      _emit(
        SyncStatus(
          status: SyncConnectionStatus.error,
          error: '$error',
          lastSyncedAt: _lastSyncedAt,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // Live remote listeners (Supabase Realtime)
  // ---------------------------------------------------------------------

  void _listen() {
    if (_listening || _disposed || _client == null) return;
    _listening = true;
    final client = _client!;

    _vehiclesSub = client.from('vehicles').stream(primaryKey: ['id']).listen(
      (rows) async {
        final ids = <String>{};
        for (final row in rows) {
          final data = _toModelMap(row);
          ids.add(data['id'] as String);
          await _applyVehicle(data);
        }
        await _reconcileVehicles(ids);
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _leadsSub = client.from('leads').stream(primaryKey: ['id']).listen(
      (rows) async {
        final ids = <String>{};
        for (final row in rows) {
          final data = _toModelMap(row);
          ids.add(data['id'] as String);
          await _applyLead(data);
        }
        await _reconcileLeads(ids);
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _testDrivesSub = client.from('test_drives').stream(primaryKey: ['id']).listen(
      (rows) async {
        for (final row in rows) {
          await _applyTestDrive(_toModelMap(row));
        }
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _settingsSub = client.from('settings').stream(primaryKey: ['id']).listen(
      (rows) async {
        for (final row in rows) {
          if (row['id'] == _settingsId) {
            await _applySettings(_toModelMap(row));
          }
        }
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
  }

  void _handleListenError(Object error, StackTrace stack) {
    debugPrint('[sync] Listener error: $error');
    _emit(
      SyncStatus(
        status: SyncConnectionStatus.error,
        error: '$error',
        lastSyncedAt: _lastSyncedAt,
      ),
    );
  }

  Future<void> _applyVehicle(Map<String, dynamic> data) async {
    final repo = _vehicles;
    if (repo == null) return;
    final vehicle = Vehicle.fromMap(data)..isDirty = false;
    _keepLocalPhotoCopies(repo, vehicle);
    await repo.save(vehicle);
  }

  /// After a photo is uploaded, the cloud row stores the public URL while the
  /// uploading device still has the compressed local copy. Keep the local
  /// path in the device's own copy so inventory renders instantly (and works
  /// offline); other devices use the cloud URL.
  void _keepLocalPhotoCopies(VehicleRepository repo, Vehicle vehicle) {
    final local = repo.getById(vehicle.id);
    if (local == null || local.photos.length != vehicle.photos.length) return;
    for (var i = 0; i < vehicle.photos.length; i++) {
      final remote = vehicle.photos[i];
      if (!remote.startsWith('http')) continue;
      final localPath = local.photos[i];
      if (localPath.isEmpty || localPath.startsWith('http')) continue;
      if (File(localPath).existsSync()) {
        vehicle.photos[i] = localPath;
      }
    }
  }

  Future<void> _applyLead(Map<String, dynamic> data) async {
    final repo = _leads;
    if (repo == null) return;
    final lead = Lead.fromMap(data)..isDirty = false;
    await repo.save(lead);
  }

  Future<void> _applyTestDrive(Map<String, dynamic> data) async {
    final repo = _testDrives;
    if (repo == null) return;
    final drive = TestDrive.fromMap(data)..isDirty = false;
    await repo.save(drive);
  }

  /// Removes local rows that were deleted on another device but were not
  /// dirty locally (dirty rows are kept until their own push succeeds).
  Future<void> _reconcileVehicles(Set<String> remoteIds) async {
    final repo = _vehicles;
    if (repo == null) return;
    for (final vehicle in repo.getAll()) {
      if (!remoteIds.contains(vehicle.id) && !vehicle.isDirty) {
        await repo.delete(vehicle.id);
      }
    }
  }

  Future<void> _reconcileLeads(Set<String> remoteIds) async {
    final repo = _leads;
    if (repo == null) return;
    for (final lead in repo.getAll()) {
      if (!remoteIds.contains(lead.id) && !lead.isDirty) {
        await repo.delete(lead.id);
      }
    }
  }

  // ---------------------------------------------------------------------
  // Column name mapping between Dart (camelCase) and Postgres (snake_case)
  // ---------------------------------------------------------------------

  Map<String, dynamic> _toDbMap(Map<String, dynamic> model) => {
        for (final entry in model.entries) _toSnake(entry.key): entry.value,
      };

  Map<String, dynamic> _toModelMap(Map<String, dynamic> row) => {
        for (final entry in row.entries) _toCamel(entry.key): entry.value,
      };

  static String _toSnake(String key) => key.replaceAllMapped(
        RegExp(r'[A-Z]'),
        (m) => '_${m.group(0)!.toLowerCase()}',
      );

  static String _toCamel(String key) {
    final parts = key.split('_');
    if (parts.length == 1) return key;
    return parts.first +
        parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
  }

  // ---------------------------------------------------------------------

  void _markSynced() {
    _lastSyncedAt = DateTime.now();
    _emit(
      SyncStatus(
        status: SyncConnectionStatus.connected,
        lastSyncedAt: _lastSyncedAt,
      ),
    );
  }

  void _emit(SyncStatus status) => _onStatusChanged?.call(status);

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _vehiclesSub?.cancel();
    await _leadsSub?.cancel();
    await _testDrivesSub?.cancel();
    await _settingsSub?.cancel();
  }
}
