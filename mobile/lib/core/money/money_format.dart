/// Money is always a whole number of paise. Nothing here uses `double`.
library;

const _maxRupeeDigits = 10;

/// `980000` becomes `₹9,800`, and `1250` becomes `₹12.50`.
///
/// With [signed], amounts above zero start with `+`.
String formatPaise(int paise, {bool signed = false}) {
  final sign = paise < 0 ? '-' : (signed && paise > 0 ? '+' : '');
  final abs = paise.abs();
  final fraction = abs % 100;
  final decimals = fraction == 0
      ? ''
      : '.${fraction.toString().padLeft(2, '0')}';
  return '$sign₹${_groupIndian(abs ~/ 100)}$decimals';
}

/// Indian grouping: the last three digits, then pairs, as in `1,00,000`.
String _groupIndian(int rupees) {
  final digits = rupees.toString();
  if (digits.length <= 3) return digits;
  final head = digits.substring(0, digits.length - 3);
  final tail = digits.substring(digits.length - 3);
  final pairs = head.replaceAllMapped(
    RegExp(r'(\d)(?=(\d\d)+$)'),
    (m) => '${m[1]},',
  );
  return '$pairs,$tail';
}

/// Reads what a person typed, such as `1,250.5`, into paise.
///
/// Returns null if it is not a valid amount with at most two decimals.
int? parseRupees(String input) {
  final text = input.replaceAll(RegExp(r'[₹,\s]'), '');
  final match = RegExp(r'^(\d*)(?:\.(\d{0,2}))?$').firstMatch(text);
  if (match == null) return null;
  final whole = match[1]!;
  final fraction = match[2] ?? '';
  if (whole.isEmpty && fraction.isEmpty) return null;
  if (whole.length > _maxRupeeDigits) return null;
  final rupees = whole.isEmpty ? 0 : int.parse(whole);
  return rupees * 100 + int.parse(fraction.padRight(2, '0'));
}
