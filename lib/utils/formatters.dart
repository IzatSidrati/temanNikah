import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class Formatters {
  static String currency(double amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  /// Formats a numeric value with Indonesian dot thousands separators:
  /// e.g. 1000000 -> "1.000.000".
  static String thousands(num amount) {
    final intVal = amount.round();
    final digits = intVal.abs().toString();
    final formatted = formatDigitsWithDots(digits);
    return intVal < 0 ? '-$formatted' : formatted;
  }

  /// Formats a raw digit string with dot separators every 3 digits from right.
  static String formatDigitsWithDots(String rawDigits) {
    if (rawDigits.isEmpty) return '';
    // Strip leading zeros unless the entire string is "0"
    final cleaned = rawDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buffer = StringBuffer();
    final len = cleaned.length;
    for (int i = 0; i < len; i++) {
      buffer.write(cleaned[i]);
      final remaining = len - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  /// Parses formatted Rupiah input like "1.000.000" back to double (1000000.0).
  static double parseCurrency(String text, {double fallback = 0.0}) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return fallback;
    return double.tryParse(digits) ?? fallback;
  }

  static String date(DateTime? dateTime) {
    if (dateTime == null) return '-';
    final formatter = DateFormat('d MMMM yyyy', 'id_ID');
    return formatter.format(dateTime);
  }

  static String dateShort(DateTime? dateTime) {
    if (dateTime == null) return '-';
    final formatter = DateFormat('d MMM yyyy', 'id_ID');
    return formatter.format(dateTime);
  }

  static String timeOnly(DateTime? dateTime) {
    if (dateTime == null) return '-';
    final formatter = DateFormat('HH:mm', 'id_ID');
    return formatter.format(dateTime);
  }
}

/// Automatically formats numeric input with dot thousand separators as the user types:
/// e.g. typing "1000000" displays "1.000.000".
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final formatted = Formatters.formatDigitsWithDots(digitsOnly);

    // Keep cursor position intuitive relative to digits typed before cursor
    final rawCursor = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, rawCursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    int newCursor = formatted.length;
    if (digitsBeforeCursor == 0) {
      newCursor = 0;
    } else {
      int seenDigits = 0;
      for (int i = 0; i < formatted.length; i++) {
        if (formatted[i] != '.') {
          seenDigits++;
          if (seenDigits == digitsBeforeCursor) {
            newCursor = i + 1;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: newCursor.clamp(0, formatted.length),
      ),
    );
  }
}
