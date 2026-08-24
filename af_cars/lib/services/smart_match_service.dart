import '../data/models/lead.dart';
import '../data/models/vehicle.dart';

/// Matches open leads against inventory using the free-text "vehicle of
/// interest" field. Handles brand/model keywords, fuel, transmission,
/// year ranges (e.g. "2020–2022") and lakh/₹ price ranges.
class SmartMatchService {
  static const List<String> _fuelKeywords = [
    'petrol',
    'diesel',
    'ev',
    'electric',
    'hybrid',
    'cng',
  ];

  static const List<String> _transmissionKeywords = [
    'manual',
    'automatic',
    'auto',
    'at',
    'amt',
  ];

  static List<Vehicle> findMatches(Lead lead, List<Vehicle> vehicles) {
    final query = lead.vehicleOfInterest.toLowerCase();
    if (query.trim().isEmpty) return const [];
    return vehicles
        .where((v) =>
            v.status == VehicleStatus.available ||
            v.status == VehicleStatus.onTestDrive)
        .where((v) => matches(v, lead))
        .toList();
  }

  static bool matches(Vehicle vehicle, Lead lead) {
    final query = lead.vehicleOfInterest.toLowerCase();
    if (query.trim().isEmpty) return false;

    if (!_fuelMatches(vehicle, query)) return false;
    if (!_transmissionMatches(vehicle, query)) return false;
    if (!_yearMatches(vehicle, query)) return false;
    if (!_priceMatches(vehicle, query)) return false;
    if (!_budgetMatches(vehicle, lead)) return false;

    final hasBrand = vehicle.brand.toLowerCase().isNotEmpty &&
        query.contains(vehicle.brand.toLowerCase());
    final modelTokens = vehicle.model.toLowerCase().split(RegExp(r'\s+'));
    final hasModel = modelTokens.any((token) =>
        token.length >= 3 && query.contains(token));

    return hasBrand || hasModel || _hasYearKeyword(query);
  }

  static bool _fuelMatches(Vehicle vehicle, String query) {
    final wanted = _fuelKeywords.where(query.contains).toList();
    if (wanted.isEmpty) return true;
    final vehicleFuel = vehicle.fuelType.label.toLowerCase();
    return wanted.any((w) {
      if (w == 'electric') return vehicleFuel == 'ev';
      if (w == 'auto') return true;
      return vehicleFuel == w;
    });
  }

  static bool _transmissionMatches(Vehicle vehicle, String query) {
    final wanted = _transmissionKeywords.where(query.contains).toList();
    if (wanted.isEmpty) return true;
    final vehicleTrans = vehicle.transmission.label.toLowerCase();
    if (wanted.any((w) => w == 'auto' || w == 'at')) {
      return vehicleTrans == 'automatic' || vehicleTrans == 'amt';
    }
    return wanted.any((w) => vehicleTrans.contains(w) || (w == 'manual' && vehicleTrans == 'manual'));
  }

  static bool _yearMatches(Vehicle vehicle, String query) {
    final range = RegExp(r'(19|20)\d{2}\s*[-–]\s*(19|20)\d{2}').firstMatch(query);
    if (range != null) {
      final parts = range.group(0)!.split(RegExp(r'\s*[-–]\s*'));
      final from = int.tryParse(parts[0]);
      final to = int.tryParse(parts[1]);
      if (from != null && to != null) {
        return vehicle.year >= from && vehicle.year <= to;
      }
    }
    final single = RegExp(r'(?<!\d)(19|20)\d{2}(?!\d)').firstMatch(query);
    if (single != null) {
      final year = int.tryParse(single.group(0)!);
      if (year != null) return vehicle.year == year;
    }
    return true;
  }

  static bool _priceMatches(Vehicle vehicle, String query) {
    // Only treat a number range as a price when a lakh/₹ unit is present,
    // so year ranges like "2020-2022" are never misread as prices.
    if (!RegExp(r'\d\s*(?:l|lakh)|(?:l|lakh)\s*\d').hasMatch(query)) {
      return true;
    }
    final lakhRange = RegExp(r'(\d+(?:\.\d+)?)\s*(?:l|lakh)?\s*[-–]\s*(\d+(?:\.\d+)?)\s*(?:l|lakh)')
        .firstMatch(query);
    if (lakhRange != null) {
      final from = double.tryParse(lakhRange.group(1)!);
      final to = double.tryParse(lakhRange.group(2)!);
      if (from != null && to != null) {
        final priceLakh = vehicle.price / 100000;
        return priceLakh >= from && priceLakh <= to;
      }
    }
    final rupeeRange = RegExp(r'₹\s*(\d+(?:[,\d]*)?)\s*[-–]\s*₹\s*(\d+(?:[,\d]*)?)')
        .firstMatch(query);
    if (rupeeRange != null) {
      final from = _parsePrice(rupeeRange.group(1));
      final to = _parsePrice(rupeeRange.group(2));
      if (from != null && to != null) {
        return vehicle.price >= from && vehicle.price <= to;
      }
    }
    return true;
  }

  static bool _hasYearKeyword(String query) =>
      RegExp(r'(19|20)\d{2}').hasMatch(query);

  static double? _parsePrice(String? raw) {
    if (raw == null) return null;
    return double.tryParse(raw.replaceAll(RegExp(r'[,\s]'), ''));
  }

  /// Uses the lead's explicit budget range (when set) so smart matches only
  /// surface vehicles the customer can actually afford.
  static bool _budgetMatches(Vehicle vehicle, Lead lead) {
    if (lead.budgetMin != null && vehicle.price < lead.budgetMin!) {
      return false;
    }
    if (lead.budgetMax != null && vehicle.price > lead.budgetMax!) {
      return false;
    }
    return true;
  }
}
