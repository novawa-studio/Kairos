import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/product_holdings.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';

StockItem stockItemOf(String productId, String condition, int allocatedPurchaseCents, {String status = 'in-stock', String? gradingCompany, String? grade}) =>
    StockItem.fromJson({
      'id': 'item-$productId-$allocatedPurchaseCents',
      'productId': productId,
      'purchaseId': 'purchase-1',
      'condition': condition,
      'gradingCompany': gradingCompany,
      'grade': grade,
      'allocatedPurchaseCents': allocatedPurchaseCents,
      'status': status,
      'createdAt': '2026-12-01T10:00:00Z',
    });

void main() {
  test('summarizes the held items of the product in the selected column', () {
    final stockItems = [
      stockItemOf('p-1', 'sealed-new', 4000),
      stockItemOf('p-1', 'sealed-new', 4501),
      stockItemOf('p-1', 'opened-complete', 1000),
      stockItemOf('p-1', 'sealed-new', 9999, status: 'sold'),
      stockItemOf('p-2', 'sealed-new', 9999),
    ];
    final summary = summarizeProductHoldings(stockItems, 'p-1', 'sealed-new');
    expect(summary.heldCount, 3);
    expect(summary.heldInColumnCount, 2);
    expect(summary.averagePurchaseCents, 4251);
    expect(summarizeProductHoldings(stockItems, 'p-1', null).averagePurchaseCents, isNull);
  });

  test('matches graded items to their graded column', () {
    final gradedItem = stockItemOf('p-1', 'graded', 20000, gradingCompany: 'psa', grade: '10');
    expect(columnKeyOfStockItem(gradedItem), 'graded|PSA|10');
  });

  test('computes the gain per item', () {
    expect(computeGainPerItemCents(5000, 4251), 749);
    expect(computeGainPerItemCents(null, 4251), isNull);
    expect(computeGainPerItemCents(5000, null), isNull);
  });
}
