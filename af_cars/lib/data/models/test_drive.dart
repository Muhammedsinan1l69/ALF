import '../../core/utils/ids.dart';

enum TestDriveStatus { active, completed }

class TestDrive {
  TestDrive({
    String? id,
    required this.vehicleId,
    required this.vehicleTitle,
    required this.salesmanName,
    required this.mileageOut,
    this.mileageIn,
    DateTime? timeOut,
    this.timeIn,
    this.distanceKm,
    this.status = TestDriveStatus.active,
    this.isDirty = true,
  })  : id = id ?? generateId('td'),
        timeOut = timeOut ?? DateTime.now();

  final String id;
  final String vehicleId;
  final String vehicleTitle;
  String salesmanName;
  int mileageOut;
  int? mileageIn;
  final DateTime timeOut;
  DateTime? timeIn;
  int? distanceKm;
  TestDriveStatus status;
  bool isDirty;

  Map<String, dynamic> toMap() => {
        'id': id,
        'vehicleId': vehicleId,
        'vehicleTitle': vehicleTitle,
        'salesmanName': salesmanName,
        'mileageOut': mileageOut,
        'mileageIn': mileageIn,
        'timeOut': timeOut.millisecondsSinceEpoch,
        'timeIn': timeIn?.millisecondsSinceEpoch,
        'distanceKm': distanceKm,
        'status': status.name,
        'isDirty': isDirty,
      };

  factory TestDrive.fromMap(Map<String, dynamic> map) => TestDrive(
        id: map['id'] as String?,
        vehicleId: map['vehicleId'] as String? ?? '',
        vehicleTitle: map['vehicleTitle'] as String? ?? '',
        salesmanName: map['salesmanName'] as String? ?? '',
        mileageOut: map['mileageOut'] as int? ?? 0,
        mileageIn: map['mileageIn'] as int?,
        timeOut: _dateFromMillis(map['timeOut'] as int?),
        timeIn: _dateFromMillisNullable(map['timeIn'] as int?),
        distanceKm: map['distanceKm'] as int?,
        status: map['status'] == TestDriveStatus.completed.name
            ? TestDriveStatus.completed
            : TestDriveStatus.active,
        isDirty: map['isDirty'] as bool? ?? true,
      );

  String get durationLabel {
    final end = timeIn ?? DateTime.now();
    final diff = end.difference(timeOut);
    final minutes = diff.inMinutes;
    if (minutes < 1) return 'Just now';
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours hr' : '$hours hr $rest min';
  }

  static DateTime _dateFromMillis(int? millis) =>
      millis == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(millis);

  static DateTime? _dateFromMillisNullable(int? millis) =>
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
}
