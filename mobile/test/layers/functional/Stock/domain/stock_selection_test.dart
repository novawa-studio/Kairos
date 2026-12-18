import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';

import '../support/stock_item_json.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('toggles one unit and a whole group', () {
    expect(toggleStockItemSelection(['a'], 'b'), ['a', 'b']);
    expect(toggleStockItemSelection(['a', 'b'], 'a'), ['b']);
    expect(groupSelectionStateOf(['a'], ['a', 'b']), GroupSelectionState.some);
    expect(groupSelectionStateOf(['a', 'b'], ['a', 'b']), GroupSelectionState.all);
    expect(groupSelectionStateOf(['c'], ['a', 'b']), GroupSelectionState.none);
    expect(toggleGroupSelection(['c', 'a'], ['a', 'b']), ['c', 'a', 'b']);
    expect(toggleGroupSelection(['a', 'c', 'b'], ['a', 'b']), ['c']);
  });

  test('drops the selected units that are no longer displayed', () {
    expect(keepDisplayedSelection(['a', 'b', 'c'], ['c', 'a']), ['a', 'c']);
  });

  test('allows selling only a non-empty selection of units in stock', () {
    final rows = buildStockItemListRows([
      StockItem.fromJson(stockItemJson(id: 'a')),
      StockItem.fromJson(stockItemJson(id: 'b', status: 'in-transit')),
    ], const {}, const {});

    expect(canSellSelection(const [], rows), isFalse);
    expect(canSellSelection(['a'], rows), isTrue);
    expect(canSellSelection(['a', 'b'], rows), isFalse);
  });

  test('words the selection count and the relocation title', () {
    expect(describeSelectionCount(1), '1 exemplaire sélectionné');
    expect(describeSelectionCount(3), '3 exemplaires sélectionnés');
    expect(describeRelocationTitle(2), 'Changer de lieu · 2 exemplaires');
  });
}
