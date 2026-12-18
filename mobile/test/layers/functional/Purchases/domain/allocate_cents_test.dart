import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/domain/allocate_cents.dart';

void main() {
  test('splits proportionally with the largest remainder', () {
    expect(allocateCents(1000, [1, 1, 1]), [334, 333, 333]);
    expect(allocateCents(1001, [2, 1]), [667, 334]);
    expect(allocateCents(100, [3000, 1000]), [75, 25]);
  });

  test('splits equally when every weight is zero', () {
    expect(allocateCents(10, [0, 0, 0]), [4, 3, 3]);
  });

  test('refuses an empty weight list or a negative total', () {
    expect(() => allocateCents(10, []), throwsRangeError);
    expect(() => allocateCents(-1, [1]), throwsRangeError);
  });
}
