import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Owns the encrypted local Hive boxes. The AES key is stored in the
/// platform keystore via [FlutterSecureStorage], so the on-disk database is
/// encrypted and a lost device does not expose showroom data.
class AppDatabase {
  static const String _keyName = 'afcars_hive_key_v1';
  static const String boxVehicles = 'vehicles';
  static const String boxLeads = 'leads';
  static const String boxTestDrives = 'test_drives';
  static const String boxSettings = 'settings';
  static const String boxDeletions = 'deletions';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  Uint8List? _encryptionKey;

  late Box vehicles;
  late Box leads;
  late Box testDrives;
  late Box settings;
  late Box deletions;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Opens all boxes. Pass [initFlutter] false when Hive was already
  /// initialized with a custom path (used by tests).
  Future<void> init({
    Uint8List? encryptionKey,
    bool initFlutter = true,
  }) async {
    if (initFlutter) {
      await Hive.initFlutter();
    }

    if (encryptionKey != null) {
      _encryptionKey = encryptionKey;
    } else {
      _encryptionKey = await _loadOrCreateKey();
    }

    final cipher = HiveAesCipher(_encryptionKey!);
    vehicles = await Hive.openBox(boxVehicles, encryptionCipher: cipher);
    leads = await Hive.openBox(boxLeads, encryptionCipher: cipher);
    testDrives = await Hive.openBox(boxTestDrives, encryptionCipher: cipher);
    settings = await Hive.openBox(boxSettings, encryptionCipher: cipher);
    deletions = await Hive.openBox(boxDeletions, encryptionCipher: cipher);
    _initialized = true;
  }

  Future<Uint8List> _loadOrCreateKey() async {
    final stored = await _secureStorage.read(key: _keyName);
    if (stored != null && stored.isNotEmpty) {
      return base64Decode(stored);
    }
    final random = Random.secure();
    final key = Uint8List.fromList(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _secureStorage.write(key: _keyName, value: base64Encode(key));
    return key;
  }

  Future<void> close() => Hive.close();
}
