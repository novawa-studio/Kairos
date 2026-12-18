import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/domain/barcode.dart';

void main() {
  group('normalizeBarcode', () {
    test('keeps a valid EAN-13 as it is', () {
      expect(normalizeBarcode('3760123456784'), '3760123456784');
    });

    test('trims the typed code', () {
      expect(normalizeBarcode('  3760123456784 '), '3760123456784');
    });

    test('prefixes a valid UPC-A with a zero', () {
      expect(normalizeBarcode('036000291452'), '0036000291452');
    });

    test('keeps a valid EAN-8', () {
      expect(normalizeBarcode('96385074'), '96385074');
    });

    test('expands an 8-digit UPC-E into a zero-prefixed UPC-A', () {
      expect(normalizeBarcode('04252614'), '0042100005264');
    });

    test('rejects a wrong check digit, letters and unsupported lengths', () {
      expect(normalizeBarcode('3760123456787'), isNull);
      expect(normalizeBarcode('ABC123'), isNull);
      expect(normalizeBarcode('12345'), isNull);
      expect(normalizeBarcode(''), isNull);
    });
  });
}
