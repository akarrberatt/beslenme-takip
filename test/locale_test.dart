import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  test('tr_TR tarih biçimi: gün ve ay adları Türkçe', () {
    final d = DateTime(2026, 3, 1); // Pazar
    expect(DateFormat('d MMMM y, EEEE', 'tr_TR').format(d),
        '1 Mart 2026, Pazar');
  });

  test('tr_TR sayı biçimi: binlik nokta, ondalık virgül', () {
    expect(NumberFormat.decimalPattern('tr_TR').format(1234.5), '1.234,5');
  });
}
