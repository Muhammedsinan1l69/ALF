enum ReferralSource { walkIn, socialMedia, call, referral, online }

extension ReferralSourceLabel on ReferralSource {
  String get label => switch (this) {
        ReferralSource.walkIn => 'Walk-in',
        ReferralSource.socialMedia => 'Social Media',
        ReferralSource.call => 'Call',
        ReferralSource.referral => 'Referral',
        ReferralSource.online => 'Online',
      };
}

/// Immutable lead record used by the dashboard and leads screens.
class Lead {
  const Lead({
    required this.id,
    required this.name,
    required this.phone,
    required this.interestedVehicle,
    required this.referralSource,
    required this.notes,
    required this.date,
  });

  final String id;
  final String name;
  final String phone;
  final String interestedVehicle;
  final ReferralSource referralSource;
  final String notes;
  final DateTime date;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
