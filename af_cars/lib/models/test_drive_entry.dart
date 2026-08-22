enum TestDriveStatus { active, completed, upcoming }

extension TestDriveStatusLabel on TestDriveStatus {
  String get label => switch (this) {
        TestDriveStatus.active => 'Active',
        TestDriveStatus.completed => 'Completed',
        TestDriveStatus.upcoming => 'Upcoming',
      };
}

/// Lightweight mock record for the Test Drives tab.
class TestDriveEntry {
  const TestDriveEntry({
    required this.id,
    required this.vehicleTitle,
    required this.customerName,
    required this.phone,
    required this.date,
    required this.status,
    this.mileageOut,
    this.mileageIn,
  });

  final String id;
  final String vehicleTitle;
  final String customerName;
  final String phone;
  final DateTime date;
  final TestDriveStatus status;
  final int? mileageOut;
  final int? mileageIn;

  String? get durationLabel {
    if (mileageOut == null || mileageIn == null) return null;
    return '${mileageIn! - mileageOut!} km driven';
  }
}
