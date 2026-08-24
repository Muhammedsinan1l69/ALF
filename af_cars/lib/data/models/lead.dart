import '../../core/utils/ids.dart';

enum ReferralSource { walkIn, socialMedia, call, referral }

enum LeadStatus { newLead, contacted, converted, closed }

extension ReferralSourceLabel on ReferralSource {
  String get label => switch (this) {
        ReferralSource.walkIn => 'Walk-in',
        ReferralSource.socialMedia => 'Social Media',
        ReferralSource.call => 'Call',
        ReferralSource.referral => 'Referral',
      };
}

extension LeadStatusLabel on LeadStatus {
  String get label => switch (this) {
        LeadStatus.newLead => 'New',
        LeadStatus.contacted => 'Contacted',
        LeadStatus.converted => 'Converted',
        LeadStatus.closed => 'Closed',
      };
}

ReferralSource referralSourceFromName(String? name) =>
    ReferralSource.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ReferralSource.walkIn,
    );

LeadStatus leadStatusFromName(String? name) => LeadStatus.values.firstWhere(
      (e) => e.name == name,
      orElse: () => LeadStatus.newLead,
    );

class Lead {
  Lead({
    String? id,
    required this.customerName,
    required this.phone,
    required this.vehicleOfInterest,
    this.location = '',
    this.budgetMin,
    this.budgetMax,
    this.referralSource = ReferralSource.walkIn,
    this.status = LeadStatus.newLead,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDirty = true,
  })  : id = id ?? generateId('lead'),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  String customerName;
  String phone;
  String location;
  String vehicleOfInterest;
  /// Optional budget range in whole rupees (e.g. 10,00,000 to 15,00,000).
  double? budgetMin;
  double? budgetMax;
  ReferralSource referralSource;
  LeadStatus status;
  String notes;
  final DateTime createdAt;
  DateTime updatedAt;
  bool isDirty;

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerName': customerName,
        'phone': phone,
        'location': location,
        'vehicleOfInterest': vehicleOfInterest,
        'budgetMin': budgetMin,
        'budgetMax': budgetMax,
        'referralSource': referralSource.name,
        'status': status.name,
        'notes': notes,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'isDirty': isDirty,
      };

  factory Lead.fromMap(Map<String, dynamic> map) => Lead(
        id: map['id'] as String?,
        customerName: map['customerName'] as String? ?? 'Unknown',
        phone: map['phone'] as String? ?? '',
        location: map['location'] as String? ?? '',
        vehicleOfInterest: map['vehicleOfInterest'] as String? ?? '',
        budgetMin: (map['budgetMin'] as num?)?.toDouble(),
        budgetMax: (map['budgetMax'] as num?)?.toDouble(),
        referralSource: referralSourceFromName(map['referralSource'] as String?),
        status: leadStatusFromName(map['status'] as String?),
        notes: map['notes'] as String? ?? '',
        createdAt: _dateFromMillis(map['createdAt'] as int?),
        updatedAt: _dateFromMillis(map['updatedAt'] as int?),
        isDirty: map['isDirty'] as bool? ?? true,
      );

  static DateTime _dateFromMillis(int? millis) =>
      millis == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(millis);

  bool get hasBudget =>
      (budgetMin != null && budgetMin! > 0) ||
      (budgetMax != null && budgetMax! > 0);
}
