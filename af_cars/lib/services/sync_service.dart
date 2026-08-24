import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/firebase/firebase_options.dart';
import '../data/models/lead.dart';
import '../data/models/test_drive.dart';
import '../data/models/vehicle.dart';
import '../data/repositories/lead_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/test_drive_repository.dart';
import '../data/repositories/vehicle_repository.dart';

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
/// [FirebaseSyncService] pushes local changes to Firestore, subscribes to
/// remote updates, and keeps the admin phone + PIN shared across devices.
abstract interface class SyncService {
  Future<void> start({
    required VehicleRepository vehicles,
    required LeadRepository leads,
    required TestDriveRepository testDrives,
    required SettingsRepository settings,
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

/// Firebase Firestore sync for ALF Cars.
///
/// The app still works when Firebase is not configured or the device is
/// offline: everything is written to the local Hive database first and sync
/// happens opportunistically.
class FirebaseSyncService implements SyncService {
  FirebaseSyncService();

  static const String _settingsDoc = 'app';

  VehicleRepository? _vehicles;
  LeadRepository? _leads;
  TestDriveRepository? _testDrives;
  SettingsRepository? _settings;
  VoidCallback? _onDataChanged;
  ValueChanged<SyncStatus>? _onStatusChanged;

  FirebaseFirestore? _firestore;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _vehiclesSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _leadsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _testDrivesSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _settingsSub;
  bool _disposed = false;
  bool _listening = false;
  DateTime? _lastSyncedAt;

  bool get isConfigured => AppFirebaseOptions.isConfigured;

  FirebaseOptions get _options => defaultTargetPlatform == TargetPlatform.iOS
      ? AppFirebaseOptions.ios
      : AppFirebaseOptions.android;

  @override
  Future<void> start({
    required VehicleRepository vehicles,
    required LeadRepository leads,
    required TestDriveRepository testDrives,
    required SettingsRepository settings,
    required VoidCallback onDataChanged,
    required ValueChanged<SyncStatus> onStatusChanged,
  }) async {
    _vehicles = vehicles;
    _leads = leads;
    _testDrives = testDrives;
    _settings = settings;
    _onDataChanged = onDataChanged;
    _onStatusChanged = onStatusChanged;

    if (!isConfigured) {
      debugPrint('[sync] Firebase not configured - running local-only.');
      _emit(
        const SyncStatus(
          status: SyncConnectionStatus.localOnly,
          error: 'Firebase not configured yet.',
        ),
      );
      return;
    }

    await _connect();
  }

  Future<void> _connect() async {
    _emit(const SyncStatus(status: SyncConnectionStatus.connecting));
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: _options);
      }
      // Anonymous auth keeps every staff device signed in so Firestore rules
      // can distinguish staff reads/writes from the public.
      await FirebaseAuth.instance.signInAnonymously();
      _firestore = FirebaseFirestore.instance;

      await _syncSettings();
      await pushPending();
      await pull();
      _listen();
      _markSynced();
    } catch (error, stack) {
      debugPrint('[sync] Firebase connection failed: $error');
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
    final firestore = _firestore;
    if (settings == null || firestore == null) return;
    final ref = firestore.collection('settings').doc(_settingsDoc);
    final snapshot = await ref.get();
    final data = snapshot.data();
    if (data != null) {
      await _applySettings(data);
    } else if (settings.hasPin ||
        (settings.adminPhone?.isNotEmpty ?? false)) {
      // First device seeds the cloud so every other device picks it up.
      await ref.set(_settingsMap(settings));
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
      'updatedAt': FieldValue.serverTimestamp(),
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

  // ---------------------------------------------------------------------
  // Push / pull
  // ---------------------------------------------------------------------

  @override
  Future<void> pushPending() async {
    final firestore = _firestore;
    final vehicles = _vehicles;
    final leads = _leads;
    final testDrives = _testDrives;
    final settings = _settings;
    if (firestore == null ||
        vehicles == null ||
        leads == null ||
        testDrives == null ||
        settings == null) {
      return;
    }
    try {
      for (final vehicle in vehicles.getAll().where((v) => v.isDirty)) {
        final clean = vehicle..isDirty = false;
        await firestore
            .collection('vehicles')
            .doc(vehicle.id)
            .set(clean.toMap(), SetOptions(merge: true));
        await vehicles.save(clean);
      }
      for (final lead in leads.getAll().where((l) => l.isDirty)) {
        final clean = lead..isDirty = false;
        await firestore
            .collection('leads')
            .doc(lead.id)
            .set(clean.toMap(), SetOptions(merge: true));
        await leads.save(clean);
      }
      for (final drive in testDrives.getAll().where((t) => t.isDirty)) {
        final clean = drive..isDirty = false;
        await firestore
            .collection('testDrives')
            .doc(drive.id)
            .set(clean.toMap(), SetOptions(merge: true));
        await testDrives.save(clean);
      }
      await firestore
          .collection('settings')
          .doc(_settingsDoc)
          .set(_settingsMap(settings), SetOptions(merge: true));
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
    final firestore = _firestore;
    if (firestore == null) return;
    try {
      final vehicleSnap = await firestore.collection('vehicles').get();
      for (final doc in vehicleSnap.docs) {
        await _applyVehicle(doc.data());
      }
      final leadSnap = await firestore.collection('leads').get();
      for (final doc in leadSnap.docs) {
        await _applyLead(doc.data());
      }
      final driveSnap = await firestore.collection('testDrives').get();
      for (final doc in driveSnap.docs) {
        await _applyTestDrive(doc.data());
      }
      final settingsSnap =
          await firestore.collection('settings').doc(_settingsDoc).get();
      if (settingsSnap.exists) {
        await _applySettings(settingsSnap.data() ?? const {});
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
  // Live remote listeners
  // ---------------------------------------------------------------------

  void _listen() {
    if (_listening || _disposed || _firestore == null) return;
    _listening = true;
    final firestore = _firestore!;

    _vehiclesSub = firestore.collection('vehicles').snapshots().listen(
      (snapshot) async {
        for (final doc in snapshot.docs) {
          await _applyVehicle(doc.data());
        }
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _leadsSub = firestore.collection('leads').snapshots().listen(
      (snapshot) async {
        for (final doc in snapshot.docs) {
          await _applyLead(doc.data());
        }
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _testDrivesSub = firestore.collection('testDrives').snapshots().listen(
      (snapshot) async {
        for (final doc in snapshot.docs) {
          await _applyTestDrive(doc.data());
        }
        _onDataChanged?.call();
      },
      onError: _handleListenError,
    );
    _settingsSub = firestore
        .collection('settings')
        .doc(_settingsDoc)
        .snapshots()
        .listen(
      (snapshot) async {
        if (snapshot.exists) {
          await _applySettings(snapshot.data() ?? const {});
          _onDataChanged?.call();
        }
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
    await repo.save(vehicle);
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
