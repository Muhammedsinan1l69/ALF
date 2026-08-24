import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:hive/hive.dart';

/// Stores app configuration and admin security data (hashed PIN, admin
/// phone for OTP recovery, acknowledged smart-match alerts).
class SettingsRepository {
  SettingsRepository(this.box);

  final Box box;

  static const String _pinKey = 'admin_pin';
  static const String _ackKey = 'acknowledged_matches';
  static const String _adminPhoneKey = 'admin_phone';
  static const String _showroomKey = 'showroom_name';
  static const String _salesmanKey = 'salesman_name';
  static const String _salesmenKey = 'salesmen';
  static const String _themeModeKey = 'theme_mode';

  bool get hasPin => box.containsKey(_pinKey);

  bool verifyPin(String pin) {
    final record = box.get(_pinKey) as Map?;
    if (record == null) return false;
    final salt = record['salt'] as String? ?? '';
    final hash = record['hash'] as String? ?? '';
    return _hashPin(pin, salt) == hash;
  }

  Future<void> setPin(String pin) async {
    final salt = _randomSalt();
    await box.put(_pinKey, {
      'salt': salt,
      'hash': _hashPin(pin, salt),
    });
  }

  Map<String, dynamic>? get pinRecord {
    final record = box.get(_pinKey) as Map?;
    return record == null ? null : Map<String, dynamic>.from(record);
  }

  /// Applies the admin PIN record synced from the cloud so every device
  /// shares the same admin PIN.
  Future<void> setPinRecord(Map<String, dynamic> record) =>
      box.put(_pinKey, record);

  String? get adminPhone => box.get(_adminPhoneKey) as String?;

  Future<void> setAdminPhone(String phone) => box.put(_adminPhoneKey, phone);

  String get showroomName => box.get(_showroomKey) as String? ?? 'ALF Cars Showroom';

  Future<void> setShowroomName(String name) => box.put(_showroomKey, name);

  String get salesmanName => box.get(_salesmanKey) as String? ?? 'Salesman';

  Future<void> setSalesmanName(String name) => box.put(_salesmanKey, name);

  /// Salesman options used by the test-drive dropdown.
  List<String> get salesmen {
    final stored = (box.get(_salesmenKey) as List?)?.cast<String>() ?? <String>[];
    final all = [...stored];
    if (!all.contains(salesmanName)) all.add(salesmanName);
    if (all.isEmpty) return const ['Salesman'];
    return all;
  }

  Future<void> setSalesmen(List<String> names) => box.put(_salesmenKey, names);

  /// Persisted theme preference ('light', 'dark' or 'system').
  String get themeModeName => box.get(_themeModeKey) as String? ?? 'system';

  Future<void> setThemeModeName(String name) => box.put(_themeModeKey, name);

  List<String> get acknowledgedMatches =>
      (box.get(_ackKey) as List?)?.cast<String>() ?? <String>[];

  Future<void> acknowledgeMatch(String key) async {
    final current = acknowledgedMatches;
    if (current.contains(key)) return;
    current.add(key);
    await box.put(_ackKey, current);
  }

  static String _hashPin(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt::$pin')).toString();

  static String _randomSalt() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }
}
