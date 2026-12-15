import 'package:flutter_test/flutter_test.dart';
import 'package:gs_pay/core/utils/formatters.dart';

void main() {
  group('rupiah', () {
    test('groups thousands with dots', () {
      expect(rupiah(45000), 'Rp 45.000');
      expect(rupiah(1250000), 'Rp 1.250.000');
      expect(rupiah(0), 'Rp 0');
    });

    test('keeps the sign in front for negatives', () {
      expect(rupiah(-5000), '-Rp 5.000');
    });
  });

  group('parseQty', () {
    test('accepts plain, comma and dot decimals', () {
      expect(parseQty('2500'), 2500);
      expect(parseQty('1,5'), 1.5);
      expect(parseQty('1.5'), 1.5);
    });

    test('accepts Indonesian thousands separators', () {
      expect(parseQty('1.000'), 1000);
      expect(parseQty('1.000,5'), 1000.5);
    });

    test('returns null for empty or invalid input', () {
      expect(parseQty(''), isNull);
      expect(parseQty('   '), isNull);
      expect(parseQty('abc'), isNull);
    });
  });

  group('formatQty / formatSignedQty', () {
    test('drops trailing zeros and uses comma decimals', () {
      expect(formatQty(5000), '5.000');
      expect(formatQty(1.5), '1,5');
      expect(formatQty(0.25), '0,25');
    });

    test('adds + only for positive changes', () {
      expect(formatSignedQty(500, 'ml'), '+500 ml');
      expect(formatSignedQty(-18, 'g'), '-18 g');
    });
  });
}
