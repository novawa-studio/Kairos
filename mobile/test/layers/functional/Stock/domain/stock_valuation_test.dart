import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';

import '../support/stock_item_json.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('a unit that is not held has no applicable value', () {
    final valueDescription = describeStockItemValue(const StockItemValuation(valueCents: 900, isApproximate: false, usedCondition: null), 500, isHeld: false);

    expect(valueDescription.state, StockItemValueState.notApplicable);
    expect(valueDescription.displayedText, '—');
    expect(valueDescription.gainCents, isNull);
  });

  test('a held unit without usable price shows "pas de prix"', () {
    expect(describeStockItemValue(null, 500, isHeld: true).displayedText, 'pas de prix');
    expect(
      describeStockItemValue(const StockItemValuation(valueCents: null, isApproximate: false, usedCondition: null), 500, isHeld: true).state,
      StockItemValueState.noPrice,
    );
  });

  test('a valued unit computes its gain and the approximation tooltip', () {
    final valueDescription = describeStockItemValue(
      const StockItemValuation(valueCents: 12000, isApproximate: true, usedCondition: 'sealed-damaged-box'),
      10000,
      isHeld: true,
    );

    expect(valueDescription.valueCents, 12000);
    expect(valueDescription.gainCents, 2000);
    expect(valueDescription.displayedText, startsWith('≈ 120,00'));
    expect(valueDescription.approximateTooltip, 'estimé à partir de l’état neuf boîte abîmée');
  });

  test('reads the stock value overview into a map of valuations', () {
    final stockValue = StockValueOverview.fromJson(stockValueJson([valuedItemJson('item-1', 1500, isApproximate: true, usedCondition: 'PSA 9')]));

    expect(stockValue.valuationsByStockItemId['item-1'], const StockItemValuation(valueCents: 1500, isApproximate: true, usedCondition: 'PSA 9'));
  });
}
