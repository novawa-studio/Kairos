import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_profit.dart';

void main() {
  test('computes the sale net with shipping only when included', () {
    expect(
      computeSaleNetCents(totalPriceCents: 5000, platformFeesCents: 300, packagingCostCents: 50, isShippingIncluded: false, shippingCostCents: 400),
      4650,
    );
    expect(
      computeSaleNetCents(totalPriceCents: 5000, platformFeesCents: 300, packagingCostCents: 50, isShippingIncluded: true, shippingCostCents: 400),
      4250,
    );
  });

  test('allocates cents by largest remainder', () {
    expect(allocateCents(100, [1, 1, 1]), [34, 33, 33]);
    expect(allocateCents(10, [0, 0]), [5, 5]);
    expect(allocateCents(101, [2, 1, 1]), [51, 25, 25]);
    expect(allocateSaleNetCents(-100, [1, 1, 1]), [-34, -33, -33]);
    expect(() => allocateCents(1, const []), throwsArgumentError);
  });

  test('previews the net profit of the selected units', () {
    expect(computePreviewNetProfitCents(4000, const []), 0);
    expect(computePreviewNetProfitCents(4000, [1000, 1500]), 1500);
    expect(computePreviewNetProfitCents(-300, [1000]), -1300);
  });
}
