import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/utils/money.dart';

void main() {
  test('rupiah formatter adds thousands separators while typing', () {
    const formatter = RupiahInputFormatter();

    TextEditingValue apply(String value) => formatter.formatEditUpdate(
      const TextEditingValue(),
      TextEditingValue(text: value),
    );

    expect(apply('0').text, '0');
    expect(apply('1000').text, '1.000');
    expect(apply('2000000').text, '2.000.000');
    expect(apply('').text, '');
  });

  test('parseRupiah accepts formatted text', () {
    expect(parseRupiah('2.000.000'), 2000000);
    expect(parseRupiah('Rp1.500'), 1500);
    expect(parseRupiah(''), isNull);
  });
}
