import 'dart:math';

/// Generates a reasonably unique, sortable id for local records.
String generateId(String prefix) {
  final random = Random.secure();
  final now = DateTime.now().microsecondsSinceEpoch;
  return '$prefix-${now.toRadixString(36)}-${random.nextInt(1 << 32).toRadixString(36)}';
}
