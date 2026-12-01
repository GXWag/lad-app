import 'package:intl/intl.dart';

final NumberFormat _decimalFormat = NumberFormat.decimalPattern('ru_RU');

/// Formats an amount stored in minor units (kopecks).
///
/// The ruble sign is separated by a non-breaking space so it never wraps away
/// from the number.
String formatMoney(
  int minor, {
  bool signed = false,
  bool forceDecimals = false,
}) {
  final negative = minor < 0;
  final absolute = minor.abs();
  final rubles = absolute ~/ 100;
  final kopecks = absolute % 100;
  final number = _decimalFormat.format(rubles);
  final fraction = (kopecks != 0 || forceDecimals)
      ? ',${kopecks.toString().padLeft(2, '0')}'
      : '';
  final sign = negative ? '−' : (signed && absolute != 0 ? '+' : '');
  return '$sign$number$fraction\u00A0₽';
}

/// Formats the raw string of the custom amount keypad.
String formatAmountInput(String raw) {
  if (raw.isEmpty) return '0';
  final parts = raw.split(',');
  final integerPart = parts.first.isEmpty ? '0' : parts.first;
  final formattedInteger = _decimalFormat.format(
    int.tryParse(integerPart) ?? 0,
  );
  if (parts.length == 1) return formattedInteger;
  return '$formattedInteger,${parts[1]}';
}

/// Parses user input such as `2 500`, `2500,50` or `2.500,50` into kopecks.
int? parseMoneyInput(String raw) {
  var cleaned = raw.replaceAll(RegExp(r'[\s\u00A0₽]'), '').trim();
  if (cleaned.isEmpty) return null;
  cleaned = cleaned.replaceAll(RegExp(r'[^0-9.,]'), '');
  if (cleaned.isEmpty) return null;

  final hasComma = cleaned.contains(',');
  final hasDot = cleaned.contains('.');
  if (hasComma && hasDot) {
    if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else {
      cleaned = cleaned.replaceAll(',', '');
    }
  } else if (hasComma) {
    cleaned = cleaned.replaceAll(',', '.');
  } else if (hasDot) {
    final dotCount = '.'.allMatches(cleaned).length;
    if (dotCount > 1) {
      cleaned = cleaned.replaceAll('.', '');
    } else {
      final fraction = cleaned.split('.').last;
      if (fraction.length == 3) {
        cleaned = cleaned.replaceAll('.', '');
      }
    }
  }

  final parts = cleaned.split('.');
  if (parts.length > 2) return null;
  if (parts.first.isEmpty && parts.length == 1) return null;
  final rubles = int.tryParse(parts.first.isEmpty ? '0' : parts.first);
  if (rubles == null) return null;
  var kopecks = 0;
  if (parts.length == 2) {
    final fraction = parts[1];
    if (fraction.isEmpty || fraction.length > 2) return null;
    kopecks = int.tryParse(fraction.padRight(2, '0')) ?? 0;
  }
  return rubles * 100 + kopecks;
}

/// Returns the raw keypad representation of an amount, e.g. `2500,50`.
String rawAmountFromMinor(int minor) {
  final absolute = minor.abs();
  final rubles = absolute ~/ 100;
  final kopecks = absolute % 100;
  final fraction = kopecks == 0 ? '' : ',${kopecks.toString().padLeft(2, '0')}';
  return '${minor < 0 ? '−' : ''}$rubles$fraction';
}

/// Formats an editable amount for text fields (no currency symbol).
String formatAmountForInput(int minor) {
  final negative = minor < 0;
  final absolute = minor.abs();
  final rubles = _decimalFormat.format(absolute ~/ 100);
  final kopecks = absolute % 100;
  final fraction = kopecks == 0 ? '' : ',${kopecks.toString().padLeft(2, '0')}';
  return '${negative ? '−' : ''}$rubles$fraction';
}
