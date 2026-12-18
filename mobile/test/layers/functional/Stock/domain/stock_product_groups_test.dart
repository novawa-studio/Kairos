import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_product_groups.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

import '../support/stock_item_json.dart';

StockItemValueDescription valued(int valueCents, int gainCents, {bool isApproximate = false}) =>
    StockItemValueDescription(state: StockItemValueState.valued, valueCents: valueCents, gainCents: gainCents, isApproximate: isApproximate);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('describes the statuses of a group in canonical order', () {
    expect(describeGroupStatus([StockItemStatus.inStock, StockItemStatus.inStock]), 'en stock');
    expect(
      describeGroupStatus([StockItemStatus.inStock, StockItemStatus.inTransit, StockItemStatus.inStock]),
      '1 en livraison · 2 en stock',
    );
  });

  test('summarises the value of a group', () {
    expect(summarizeGroupValue([const StockItemValueDescription.notApplicable()]).state, StockItemValueState.notApplicable);
    final singleHeld = valued(100, 10, isApproximate: true);
    expect(summarizeGroupValue([singleHeld, const StockItemValueDescription.notApplicable()]), singleHeld);
    expect(summarizeGroupValue([valued(100, 10), const StockItemValueDescription.noPrice()]).state, StockItemValueState.noPrice);
    final summary = summarizeGroupValue([valued(100, 10, isApproximate: true), valued(300, -20), valued(50, 5, isApproximate: true)]);
    expect(summary.valueCents, 450);
    expect(summary.gainCents, -5);
    expect(summary.isApproximate, isTrue);
    expect(summary.approximateTooltip, '2 exemplaires estimés à partir d’un autre état');
    expect(summarizeGroupValue([valued(100, 10), valued(300, -20)]).approximateTooltip, isNull);
  });

  test('groups sorted rows by product in order of first appearance', () {
    final rows = buildStockItemListRows([
      StockItem.fromJson(stockItemJson(id: 'a', productId: 'p1', productName: 'Coffret', locationId: 'l1', allocatedPurchaseCents: 1000)),
      StockItem.fromJson(stockItemJson(id: 'b', productId: 'p2', productName: 'Display')),
      StockItem.fromJson(stockItemJson(
        id: 'c',
        productId: 'p1',
        productName: 'Coffret',
        condition: 'opened-complete',
        status: 'sold',
        allocatedPurchaseCents: 2000,
      )),
    ], const {}, const {'l1': 'Cave'});

    final groups = groupStockRowsByProduct(rows);

    expect(groups.map((group) => group.productId), ['p1', 'p2']);
    expect(groups.first.unitIds, ['a', 'c']);
    expect(groups.first.conditionText, '2 états');
    expect(groups.first.locationText, '2 lieux');
    expect(groups.first.statusText, '1 en stock · 1 vendu');
    expect(groups.first.cardStatusText, '1 en stock · 1 vendu');
    expect(groups.first.purchasePriceCents, 3000);
    expect(groups.first.valueDescription.state, StockItemValueState.noPrice);
    expect(groups.last.conditionText, 'neuf scellé');
    expect(groups.last.cardStatusText, isNull);
  });
}
