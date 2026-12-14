import 'package:flutter_test/flutter_test.dart';

import 'package:expense_tracker/services/receipt_scanner.dart';

/// Lines stacked top to bottom, 10 px each, unless a row is given.
List<ReceiptLine> lines(List<(String, int)> rows) => [
  for (final (text, row) in rows)
    (text: text, top: row * 10.0, bottom: row * 10.0 + 8),
];

void main() {
  group('receiptTotal', () {
    test('reads the amount on the TOPLAM line', () {
      expect(
        receiptTotal(
          lines([
            ('MİGROS TİC. A.Ş.', 0),
            ('TARİH: 14.12.2026 SAAT: 12:30', 1),
            ('EKMEK *10,00', 2),
            ('SÜT *45,00', 3),
            ('TOPKDV *5,00', 4),
            ('TOPLAM *55,00', 5),
            ('NAKİT *100,00', 6),
            ('PARA ÜSTÜ *45,00', 7),
          ]),
        ),
        55.0,
      );
    });

    test('matches a label and price split into two columns', () {
      expect(
        receiptTotal(
          lines([
            ('KDV', 4),
            ('*8,39', 4),
            ('Toplam', 5),
            ('*1.234,50', 5),
            ('*2.000,00', 6),
          ]),
        ),
        1234.5,
      );
    });

    test('ignores subtotal and falls back to the largest amount', () {
      expect(
        receiptTotal(
          lines([
            ('ARA TOPLAM 40,00', 0),
            ('İNDİRİM 4,00', 1),
            ('TOPLAM 36,00', 2),
          ]),
        ),
        36.0,
      );
      expect(receiptTotal(lines([('KAHVE 30.00', 0), ('KEK 25.00', 1)])), 30.0);
    });

    test('returns null without any amount', () {
      expect(receiptTotal(lines([('TEŞEKKÜRLER 14.12.2026', 0)])), isNull);
      expect(receiptTotal([]), isNull);
    });
  });
}
