import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

import '../support/stock_item_json.dart';

List<StockItemListRow> rowsOf(List<Map<String, Object?>> stockItemsJson, Map<String, StockItemValuation> valuations) => buildStockItemListRows(
      [for (final stockItemJsonRow in stockItemsJson) StockItem.fromJson(stockItemJsonRow)],
      valuations,
      const {'location-1': 'Cave'},
    );

StockItemValuation valuedAt(int? valueCents) => StockItemValuation(valueCents: valueCents, isApproximate: false, usedCondition: null);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('builds one display row per stock item', () {
    final rows = rowsOf([
      stockItemJson(id: 'item-1', locationId: 'location-1', status: 'in-transit'),
      stockItemJson(id: 'item-2', locationId: 'unknown-location', gradingCompany: 'PSA', grade: '10', status: 'sold'),
      stockItemJson(id: 'item-3'),
    ], {'item-1': valuedAt(5000)});

    expect(rows[0].locationText, 'Cave');
    expect(rows[0].cardStatusText, 'en livraison');
    expect(rows[0].purchasedOnText, '02/11/2026');
    expect(rows[0].gainCents, 1000);
    expect(rows[1].locationText, '—');
    expect(rows[1].conditionText, 'PSA 10');
    expect(rows[1].valueDescription.state, StockItemValueState.notApplicable);
    expect(rows[2].cardStatusText, isNull);
    expect(rows[2].locationText, '—');
    expect(rows[2].valueDescription.state, StockItemValueState.noPrice);
  });

  test('sorts rows by gain or value with missing figures last, and by French name', () {
    final rows = rowsOf([
      stockItemJson(id: 'a', productName: 'Écrin'),
      stockItemJson(id: 'b', productName: 'abri'),
      stockItemJson(id: 'c', productName: 'Zèbre'),
    ], {'a': valuedAt(3000), 'c': valuedAt(9000)});

    expect(sortStockItemListRows(rows, StockSortKey.recent).map((row) => row.id), ['a', 'b', 'c']);
    expect(sortStockItemListRows(rows, StockSortKey.gain).map((row) => row.id), ['c', 'a', 'b']);
    expect(sortStockItemListRows(rows, StockSortKey.estimatedValue).map((row) => row.id), ['c', 'a', 'b']);
    expect(sortStockItemListRows(rows, StockSortKey.name).map((row) => row.id), ['b', 'a', 'c']);
  });

  test('summarises the held, priced and unpriced units', () {
    final rows = rowsOf([
      stockItemJson(id: 'a', allocatedPurchaseCents: 1000),
      stockItemJson(id: 'b', allocatedPurchaseCents: 2000),
      stockItemJson(id: 'c'),
      stockItemJson(id: 'd', status: 'sold'),
    ], {'a': valuedAt(1500), 'b': valuedAt(2500)});

    expect(summarizeStockList(rows), '3 exemplaires · valeur 40,00\u00a0€ pour 30,00\u00a0€ investis · 1 sans prix, non compté');
    expect(summarizeStockList(rowsOf([stockItemJson(status: 'sold')], const {})), isNull);
    expect(describeUnpricedCount(2), '2 sans prix, non comptés');
  });

  test('describes the queued price refresh', () {
    expect(describeQueuedPriceRefresh(0), 'Aucun produit à relever.');
    expect(describeQueuedPriceRefresh(1), '1 produit programmé');
    expect(describeQueuedPriceRefresh(4), '4 produits programmés');
  });

  test('maps the filters to the stock items query', () {
    expect(const StockListFilters(search: '  ').toQuery(), {'status': null, 'category': null, 'locationId': null, 'search': null});
    expect(
      const StockListFilters(search: ' dracau ', status: StockItemStatus.soldInTransit, category: ProductCategory.toy, locationId: 'location-1').toQuery(),
      {'status': 'sold-in-transit', 'category': 'toy', 'locationId': 'location-1', 'search': 'dracau'},
    );
    expect(StockListFilters.fromQueryParameters(const {'status': 'in-stock', 'category': 'nope'}), const StockListFilters(status: StockItemStatus.inStock));
    expect(StockListMode.fromCode('by-unit'), StockListMode.byUnit);
    expect(StockListMode.fromCode('garbage'), StockListMode.byProduct);
  });
}
