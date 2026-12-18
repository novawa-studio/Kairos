import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/platform_fee.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';

void main() {
  const vintedRate = PlatformFeeRate(id: 'rate-1', platform: 'Vinted ', feeBasisPoints: 500, fixedFeeCents: 70);

  test('finds the rate of a platform case-insensitively', () {
    expect(findPlatformFeeRate(const [vintedRate], ' vinted'), vintedRate);
    expect(findPlatformFeeRate(const [vintedRate], '  '), isNull);
    expect(findPlatformFeeRate(const [vintedRate], 'eBay'), isNull);
  });

  test('suggests the fees from the total price and the packaging from the latest sale', () {
    expect(computePlatformFeeCents(1250, vintedRate), 133);
    expect(suggestPlatformFeesCents(const [vintedRate], 'VINTED', '12,50'), 133);
    expect(suggestPlatformFeesCents(const [vintedRate], 'VINTED', 'douze'), isNull);
    expect(suggestPlatformFeesCents(const [vintedRate], 'eBay', '12,50'), isNull);
    expect(suggestPackagingCostCents(80), 80);
    expect(suggestPackagingCostCents(0), isNull);
    expect(suggestPackagingCostCents(null), isNull);
    expect(typedOrSuggestedAmountText(null, 133), '1,33');
    expect(typedOrSuggestedAmountText(null, null), '');
    expect(typedOrSuggestedAmountText('', 133), '');
  });

  test('merges the saved platforms before the default suggestions', () {
    expect(mergePlatformSuggestions(['vinted', ' ', 'Shopify'], platformSuggestions), ['vinted', 'Shopify', 'eBay', 'Leboncoin', 'Cardmarket', 'Main propre']);
  });
}
