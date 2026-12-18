import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_stock_groups.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';

import '../../Stock/support/stock_item_json.dart';

void main() {
  final stockItems = [
    StockItem.fromJson(stockItemJson(id: 'new-2', productId: 'p1', productName: 'Coffret', purchasedOn: '2026-11-05')),
    StockItem.fromJson(stockItemJson(id: 'new-1', productId: 'p1', productName: 'Coffret', purchasedOn: '2026-11-01')),
    StockItem.fromJson(stockItemJson(id: 'open-1', productId: 'p1', productName: 'Coffret', condition: 'opened-complete')),
    StockItem.fromJson(stockItemJson(
      id: 'card-1',
      productId: 'p2',
      productName: 'Amphinobi',
      productCategory: 'graded-card',
      condition: 'graded',
      gradingCompany: 'PSA',
      grade: '10',
      certificateNumber: '777',
    )),
    StockItem.fromJson(stockItemJson(
      id: 'card-2',
      productId: 'p2',
      productName: 'Amphinobi',
      productCategory: 'graded-card',
      condition: 'graded',
      gradingCompany: 'PSA',
      grade: '9',
    )),
  ];

  test('groups units by product and condition, graded units alone, sorted by title', () {
    final groups = groupStockItemsForSale(stockItems);

    expect(groups.map((group) => group.title), [
      'Amphinobi · PSA 10 · n° 777',
      'Amphinobi · PSA 9',
      'Coffret · neuf scellé',
      'Coffret · ouvert complet',
    ]);
    expect(groups[2].groupKey, 'p1|sealed-new');
    expect(groups[2].stockItemIds, ['new-1', 'new-2']);
    expect(groups[0].groupKey, 'unit|card-1');
  });

  test('adds the oldest unit and removes the latest selected one', () {
    final sealedGroup = groupStockItemsForSale(stockItems).firstWhere((group) => group.groupKey == 'p1|sealed-new');

    final withOne = addOldestUnitOfGroup(const [], sealedGroup);
    final withTwo = addOldestUnitOfGroup(['card-1', ...withOne], sealedGroup);

    expect(withOne, ['new-1']);
    expect(withTwo, ['card-1', 'new-1', 'new-2']);
    expect(addOldestUnitOfGroup(withTwo, sealedGroup), withTwo);
    expect(removeLatestUnitOfGroup(['new-2', 'card-1', 'new-1'], sealedGroup), ['new-2', 'card-1']);
    expect(removeAllUnitsOfGroup(['new-2', 'card-1', 'new-1'], sealedGroup), ['card-1']);
  });

  test('lists the chosen groups in selection order and the pickable remainder', () {
    final groups = groupStockItemsForSale(stockItems);

    final chosenGroups = listChosenSaleStockGroups(groups, ['new-2', 'card-2', 'new-1', 'unknown']);
    expect(chosenGroups.map((chosenGroup) => (chosenGroup.group.title, chosenGroup.selectedCount)), [
      ('Coffret · neuf scellé', 2),
      ('Amphinobi · PSA 9', 1),
    ]);
    expect(chosenGroups.first.canAddUnit, isFalse);
    expect(chosenGroups.first.canRemoveUnit, isTrue);
    expect(chosenGroups.last.canRemoveUnit, isFalse);

    final pickableGroups = listPickableSaleStockGroups(groups, ['new-2']);
    expect(pickableGroups.map((pickableGroup) => pickableGroup.subtitle), ['1 en stock', '1 en stock', '1 en stock', '1 en stock']);
    expect(listPickableSaleStockGroups(groups, ['new-1', 'new-2']).length, 3);
  });
}
