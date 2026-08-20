import 'package:intl/intl.dart';

final NumberFormat _currency = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '\u20B9',
  decimalDigits: 0,
);

String formatPrice(num price) => _currency.format(price);

String formatKm(num km) => '${NumberFormat.decimalPattern('en_IN').format(km)} km';

String formatDate(DateTime date) => DateFormat('d MMM yyyy, h:mm a').format(date);

String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

String formatDateTime(DateTime date) => DateFormat('h:mm a, d MMM yyyy').format(date);

/// Compact relative timestamp, e.g. "just now", "2 min ago", "3 hr ago".
String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 7) return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
  return DateFormat('d MMM yyyy').format(date);
}

/// Normalizes a phone number for WhatsApp: keeps digits, prefixes 91 when a
/// 10-digit Indian number is supplied.
String normalizePhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) return '91$digits';
  return digits;
}

bool isPhoneValid(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 10 && digits.length <= 15;
}
