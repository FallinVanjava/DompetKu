import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rupiah = NumberFormat.decimalPattern('id_ID');

String formatRupiah(int amount) => 'Rp${_rupiah.format(amount)}';

String formatSignedRupiah(int amount) =>
    '${amount < 0 ? '−' : '+'}${formatRupiah(amount.abs())}';

int? parseRupiah(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// Keeps the numeric value typed but renders thousands separators live,
/// e.g. `2000000` becomes `2.000.000`.
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final value = int.tryParse(digits);
    if (value == null) return oldValue;
    final formatted = _rupiah.format(value);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
