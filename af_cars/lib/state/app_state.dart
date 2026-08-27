import 'dart:async';

import 'package:flutter/material.dart';

import '../data/db/app_database.dart';
import '../data/models/lead.dart';
import '../data/models/test_drive.dart';
import '../data/models/vehicle.dart';
import '../data/repositories/deletion_repository.dart';
import '../data/repositories/lead_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/test_drive_repository.dart';
import '../data/repositories/vehicle_repository.dart';
import '../services/smart_match_service.dart';
import '../services/sync_service.dart';

class MatchAlert {
  MatchAlert({required this.lead, required this.vehicle});

  final Lead lead;
  final Vehicle vehicle;

  String get key => '${lead.id}|${vehicle.id}';
}

/// Central application state. Writes hit the local (encrypted) Hive boxes
/// instantly and UI listeners are notified on the same frame — no spinners,
/// no offline crashes. Cloud sync is triggered opportunistically for Phase 2.
class AppState extends ChangeNotifier {
  AppState({
    required AppDatabase db,
    required this.syncService,
  })  : settings = SettingsRepository(db.settings),
        _vehiclesRepo = VehicleRepository(db.vehicles),
        _leadsRepo = LeadRepository(db.leads),
        _testDrivesRepo = TestDriveRepository(db.testDrives),
        _deletionsRepo = DeletionRepository(db.deletions);

  final SyncService syncService;

  final SettingsRepository settings;
  final VehicleRepository _vehiclesRepo;
  final LeadRepository _leadsRepo;
  final TestDriveRepository _testDrivesRepo;
  final DeletionRepository _deletionsRepo;

  List<Vehicle> _vehicles = [];
  List<Lead> _leads = [];
  List<TestDrive> _testDrives = [];
  bool _adminUnlocked = false;
  MatchAlert? _pendingMatchPopup;
  SyncStatus _syncStatus = const SyncStatus();

  bool get adminUnlocked => _adminUnlocked;

  /// A vehicle that just matched an open lead. The UI shows it as a
  /// persistent popup that only closes when the salesman minimises it.
  MatchAlert? get pendingMatchPopup => _pendingMatchPopup;

  SyncStatus get syncStatus => _syncStatus;

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  List<Lead> get leads {
    final sorted = [..._leads]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  List<TestDrive> get testDrives {
    final sorted = [..._testDrives]
      ..sort((a, b) => b.timeOut.compareTo(a.timeOut));
    return List.unmodifiable(sorted);
  }

  List<TestDrive> get activeTestDrives =>
      testDrives.where((t) => t.status == TestDriveStatus.active).toList();

  List<TestDrive> get completedTestDrives =>
      testDrives.where((t) => t.status == TestDriveStatus.completed).toList();

  ThemeMode get themeMode => ThemeMode.values.firstWhere(
        (m) => m.name == settings.themeModeName,
        orElse: () => ThemeMode.system,
      );

  Future<void> setThemeMode(ThemeMode mode) async {
    await settings.setThemeModeName(mode.name);
    notifyListeners();
  }

  Vehicle? vehicleById(String id) {
    for (final v in _vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  Lead? leadById(String id) {
    for (final l in _leads) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Loads the local database into memory. Runs once at startup.
  void load() {
    _vehicles = _vehiclesRepo.getAll();
    _leads = _leadsRepo.getAll();
    _testDrives = _testDrivesRepo.getAll();
    _reconcileTestDriveStatus();
    notifyListeners();
  }

  /// Connects cloud sync (Supabase when configured, otherwise local-only).
  Future<void> startSync() async {
    await syncService.start(
      vehicles: _vehiclesRepo,
      leads: _leadsRepo,
      testDrives: _testDrivesRepo,
      settings: settings,
      deletions: _deletionsRepo,
      onDataChanged: _reloadFromDisk,
      onStatusChanged: (status) {
        _syncStatus = status;
        notifyListeners();
      },
    );
  }

  void _reloadFromDisk() {
    _vehicles = _vehiclesRepo.getAll();
    _leads = _leadsRepo.getAll();
    _testDrives = _testDrivesRepo.getAll();
    _reconcileTestDriveStatus();
    notifyListeners();
  }

  /// If a vehicle is marked "On Test Drive" but no active drive exists
  /// (or vice-versa), correct the status from the test-drive log.
  void _reconcileTestDriveStatus() {
    final activeVehicleIds = _testDrives
        .where((t) => t.status == TestDriveStatus.active)
        .map((t) => t.vehicleId)
        .toSet();
    for (final v in _vehicles) {
      final shouldBeOnDrive = activeVehicleIds.contains(v.id);
      if (shouldBeOnDrive && v.status == VehicleStatus.available) {
        v.status = VehicleStatus.onTestDrive;
        v.isDirty = true;
      } else if (!shouldBeOnDrive && v.status == VehicleStatus.onTestDrive) {
        v.status = VehicleStatus.available;
        v.isDirty = true;
      }
    }
  }

  // ---------------------------------------------------------------------
  // Vehicles
  // ---------------------------------------------------------------------

  void addVehicle(Vehicle vehicle) {
    _vehicles.add(vehicle);
    _schedule(_vehiclesRepo.save(vehicle));
    syncService.pushPending();
    _queueMatchPopup(vehicle);
    notifyListeners();
  }

  /// Finds open leads matching the newly added vehicle and raises a
  /// persistent popup so the salesman contacts the customer immediately.
  void _queueMatchPopup(Vehicle vehicle) {
    if (_pendingMatchPopup != null) return;
    for (final lead in _leads.where((l) =>
        l.status == LeadStatus.newLead || l.status == LeadStatus.contacted)) {
      final matches = SmartMatchService.findMatches(lead, [vehicle]);
      if (matches.isNotEmpty) {
        _pendingMatchPopup = MatchAlert(lead: lead, vehicle: vehicle);
        return;
      }
    }
  }

  /// Called when the salesman minimises/closes the match popup. The alert
  /// remains in the Alerts screen until acknowledged there.
  void dismissMatchPopup() {
    if (_pendingMatchPopup == null) return;
    _pendingMatchPopup = null;
    notifyListeners();
  }

  void updateVehicle(Vehicle updated) {
    final index = _vehicles.indexWhere((v) => v.id == updated.id);
    if (index == -1) return;
    _vehicles[index] = updated;
    _schedule(_vehiclesRepo.save(updated));
    syncService.pushPending();
    notifyListeners();
  }

  Future<void> deleteVehicle(String id) async {
    _vehicles.removeWhere((v) => v.id == id);
    await _deletionsRepo.add('vehicles:$id');
    _schedule(_vehiclesRepo.delete(id));
    syncService.pushPending();
    notifyListeners();
  }

  /// Updates a vehicle's sale status. "On Test Drive" is managed by the
  /// test-drive flow and cannot be set manually here.
  void setVehicleStatus(String vehicleId, VehicleStatus status) {
    if (status == VehicleStatus.onTestDrive) return;
    final vehicle = vehicleById(vehicleId);
    if (vehicle == null || vehicle.status == status) return;
    vehicle.status = status;
    vehicle.isDirty = true;
    vehicle.updatedAt = DateTime.now();
    _schedule(_vehiclesRepo.save(vehicle));
    syncService.pushPending();
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Leads
  // ---------------------------------------------------------------------

  void addLead(Lead lead) {
    _leads.add(lead);
    _schedule(_leadsRepo.save(lead));
    syncService.pushPending();
    notifyListeners();
  }

  void updateLeadStatus(String leadId, LeadStatus status) {
    final lead = leadById(leadId);
    if (lead == null) return;
    lead.status = status;
    lead.isDirty = true;
    _schedule(_leadsRepo.save(lead));
    syncService.pushPending();
    notifyListeners();
  }

  Future<void> deleteLead(String leadId) async {
    _leads.removeWhere((l) => l.id == leadId);
    await _deletionsRepo.add('leads:$leadId');
    _schedule(_leadsRepo.delete(leadId));
    syncService.pushPending();
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Test drives
  // ---------------------------------------------------------------------

  /// Returns false when the vehicle cannot be driven (missing or not
  /// available).
  bool startTestDrive({
    required String vehicleId,
    required int mileageOut,
    required String salesmanName,
  }) {
    final vehicle = vehicleById(vehicleId);
    if (vehicle == null || vehicle.status != VehicleStatus.available) {
      return false;
    }
    final entry = TestDrive(
      vehicleId: vehicle.id,
      vehicleTitle: vehicle.title,
      salesmanName: salesmanName,
      mileageOut: mileageOut,
    );
    vehicle.status = VehicleStatus.onTestDrive;
    vehicle.isDirty = true;
    _testDrives.add(entry);
    _schedule(_testDrivesRepo.save(entry));
    _schedule(_vehiclesRepo.save(vehicle));
    syncService.pushPending();
    notifyListeners();
    return true;
  }

  /// Returns false when the drive is not active or the return odometer is
  /// lower than the departure reading.
  bool completeTestDrive(String entryId, int mileageIn) {
    final entry = _testDrives
        .where((t) => t.id == entryId && t.status == TestDriveStatus.active)
        .firstOrNull;
    if (entry == null || mileageIn < entry.mileageOut) return false;

    entry.status = TestDriveStatus.completed;
    entry.mileageIn = mileageIn;
    entry.timeIn = DateTime.now();
    entry.distanceKm = mileageIn - entry.mileageOut;
    entry.isDirty = true;
    _schedule(_testDrivesRepo.save(entry));

    final vehicle = vehicleById(entry.vehicleId);
    if (vehicle != null && vehicle.status == VehicleStatus.onTestDrive) {
      vehicle.status = VehicleStatus.available;
      vehicle.isDirty = true;
      _schedule(_vehiclesRepo.save(vehicle));
    }
    syncService.pushPending();
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------------
  // Smart matching
  // ---------------------------------------------------------------------

  List<MatchAlert> get matchAlerts {
    final acknowledged = settings.acknowledgedMatches.toSet();
    final alerts = <MatchAlert>[];
    final seen = <String>{};
    for (final lead in _leads.where((l) =>
        l.status == LeadStatus.newLead || l.status == LeadStatus.contacted)) {
      for (final vehicle in SmartMatchService.findMatches(lead, _vehicles)) {
        final alert = MatchAlert(lead: lead, vehicle: vehicle);
        if (!acknowledged.contains(alert.key) && seen.add(alert.key)) {
          alerts.add(alert);
        }
      }
    }
    return alerts;
  }

  void acknowledgeMatch(MatchAlert alert) {
    _schedule(settings.acknowledgeMatch(alert.key));
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Admin security
  // ---------------------------------------------------------------------

  bool verifyPin(String pin) {
    final ok = settings.verifyPin(pin);
    if (ok) _adminUnlocked = true;
    notifyListeners();
    return ok;
  }

  Future<void> setAdminPin(String pin) async {
    await settings.setPin(pin);
    await syncService.pushPending();
    notifyListeners();
  }

  Future<void> resetAdminPin(String pin) => setAdminPin(pin);

  void lockAdmin() {
    _adminUnlocked = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Sync status
  // ---------------------------------------------------------------------

  int get pendingSyncCount =>
      _vehicles.where((v) => v.isDirty).length +
      _leads.where((l) => l.isDirty).length +
      _testDrives.where((t) => t.isDirty).length;

  // ---------------------------------------------------------------------
  // Stats
  // ---------------------------------------------------------------------

  int get availableCount =>
      _vehicles.where((v) => v.status == VehicleStatus.available).length;

  int get onTestDriveCount =>
      _vehicles.where((v) => v.status == VehicleStatus.onTestDrive).length;

  int get bookedCount =>
      _vehicles.where((v) => v.status == VehicleStatus.booked).length;

  int get soldCount =>
      _vehicles.where((v) => v.status == VehicleStatus.sold).length;

  int get ownedCount =>
      _vehicles.where((v) => v.ownershipType == OwnershipType.owned).length;

  int get parkAndSaleCount =>
      _vehicles.where((v) => v.ownershipType == OwnershipType.parkAndSale).length;

  int get openLeadCount => _leads
      .where((l) => l.status == LeadStatus.newLead || l.status == LeadStatus.contacted)
      .length;

  int get totalVehicles => _vehicles.length;

  Future<void> _schedule(Future<void> future) async {
    try {
      await future;
    } catch (error, stack) {
      debugPrint('[db] Failed to persist: $error');
      debugPrintStack(stackTrace: stack);
    }
  }
}
