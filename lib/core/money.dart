import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Largest amount accepted by the app: ₱999,999,999.99.
const int maxAmountCentavos = 99999999999;

final NumberFormat _pesoFormat = NumberFormat.currency(
  locale: 'en_PH',
  symbol: '₱',
  decimalDigits: 2,
);

/// Formats an integer number of centavos as Philippine pesos.
///
/// Example: `125050` becomes `₱1,250.50`.
String formatPesos(int centavos, {bool showPlusSign = false}) {
  final formatted = _pesoFormat.format(centavos.abs() / 100);
  if (centavos < 0) return '-$formatted';
  if (showPlusSign && centavos > 0) return '+$formatted';
  return formatted;
}

/// Parses user input such as `1250`, `1250.5`, or `1250.50` into centavos.
///
/// Returns `null` when the input is not a valid amount with at most two
/// decimal places, or when it is larger than [maxAmountCentavos].
int? parsePesoToCentavos(String input) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(input.trim());
  if (match == null) return null;

  final whole = int.parse(match.group(1)!);
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  final centavos = whole * 100 + int.parse(fraction);

  if (centavos > maxAmountCentavos) return null;
  return centavos;
}

/// Converts centavos into text suitable for an amount input field.
///
/// Example: `125050` becomes `1250.50`.
String centavosToInput(int centavos) {
  if (centavos < 0) return '-${centavosToInput(-centavos)}';
  final whole = centavos ~/ 100;
  final fraction = (centavos % 100).toString().padLeft(2, '0');
  return '$whole.$fraction';
}

/// Restricts amount fields to digits with an optional decimal point and at
/// most two decimal places.
class PesoAmountInputFormatter extends TextInputFormatter {
  const PesoAmountInputFormatter();

  static final RegExp _pattern = RegExp(r'^\d{0,9}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    if (!_pattern.hasMatch(newValue.text)) return oldValue;
    return newValue;
  }
}
