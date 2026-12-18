import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item_detail.dart';

import '../support/stock_item_json.dart';

void main() {
  test('links to the product prices column of the unit', () {
    expect(buildProductPricesPath(StockItem.fromJson(stockItemJson(productId: 'p1', condition: 'opened-complete'))), '/produits/p1?condition=opened-complete');
    final gradedCard = StockItem.fromJson(stockItemJson(
      productId: 'p2',
      productCategory: 'graded-card',
      condition: 'graded',
      gradingCompany: 'collect  grade',
      grade: ' 9  5 ',
    ));
    expect(priceColumnKeyOf(gradedCard), 'graded|COLLECT GRADE|9 5');
    expect(buildProductPricesPath(gradedCard), '/produits/p2?condition=graded%7CCOLLECT%20GRADE%7C9%205');
  });

  test('warns about the purchase cancellation', () {
    expect(
      describePurchaseCancellation(1),
      'Cet achat et son exemplaire seront supprimés, ainsi que les dettes non soldées liées à cet achat ou à ses exemplaires. '
      'L’annulation est refusée si un exemplaire est vendu ou si une dette liée est soldée.',
    );
    expect(describePurchaseCancellation(3), startsWith('Cet achat et ses 3 exemplaires seront supprimés, ainsi que'));
  });

  test('builds the edit body, with grading fields only for graded cards', () {
    const editedValues = StockItemEditedValues(
      condition: 'graded',
      locationId: null,
      notes: '  ',
      gradingCompany: ' PSA ',
      grade: '',
      certificateNumber: ' 123 ',
    );

    expect(editedValues.toChangesBody(isGradedCard: false), {'condition': 'graded', 'locationId': null, 'notes': null});
    expect(editedValues.toChangesBody(isGradedCard: true), {
      'condition': 'graded',
      'locationId': null,
      'notes': null,
      'gradingCompany': 'PSA',
      'grade': null,
      'certificateNumber': '123',
    });
    expect(
      const StockItemEditedValues(condition: 'good', locationId: 'l1', notes: ' Rayure ', gradingCompany: '', grade: '', certificateNumber: '')
          .toChangesBody(isGradedCard: false)['notes'],
      ' Rayure ',
    );
  });

  test('describes the catalogue journal entries', () {
    expect(describeChangedValue(null), '—');
    expect(describeChangedValue({'barcode': '3760'}), '3760');
    expect(describeChangedValue({'name': 'Coffret'}), '{"name":"Coffret"}');
    expect(describeChangedValue(12), '12');
    expect(describeChangedValue('Coffret'), 'Coffret');
    final creation = CatalogueChange.fromJson(const {
      'id': 'change-1',
      'fieldName': '*',
      'previousValue': null,
      'newValue': 'Coffret',
      'changedAt': '2026-12-18T09:41:07.123Z',
    });
    expect(creation.title, 'Création du produit');
    expect(creation.subtitle, '2026-12-18 · — → Coffret');
  });
}
