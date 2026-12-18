import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

enum GroupSelectionState { all, some, none }

GroupSelectionState groupSelectionStateOf(List<String> selectedStockItemIds, List<String> groupUnitIds) {
  final selectedUnitCount = groupUnitIds.where(selectedStockItemIds.contains).length;
  if (selectedUnitCount == 0) {
    return GroupSelectionState.none;
  }
  return selectedUnitCount == groupUnitIds.length ? GroupSelectionState.all : GroupSelectionState.some;
}

List<String> toggleStockItemSelection(List<String> selectedStockItemIds, String stockItemId) => selectedStockItemIds.contains(stockItemId)
    ? [for (final selectedId in selectedStockItemIds) if (selectedId != stockItemId) selectedId]
    : [...selectedStockItemIds, stockItemId];

List<String> toggleGroupSelection(List<String> selectedStockItemIds, List<String> groupUnitIds) {
  if (groupSelectionStateOf(selectedStockItemIds, groupUnitIds) == GroupSelectionState.all) {
    return [for (final selectedId in selectedStockItemIds) if (!groupUnitIds.contains(selectedId)) selectedId];
  }
  return [...selectedStockItemIds, for (final unitId in groupUnitIds) if (!selectedStockItemIds.contains(unitId)) unitId];
}

List<String> keepDisplayedSelection(List<String> selectedStockItemIds, Iterable<String> displayedStockItemIds) {
  final displayedIds = displayedStockItemIds.toSet();
  return [for (final selectedId in selectedStockItemIds) if (displayedIds.contains(selectedId)) selectedId];
}

bool canSellSelection(List<String> selectedStockItemIds, List<StockItemListRow> rows) {
  if (selectedStockItemIds.isEmpty) {
    return false;
  }
  final statusById = {for (final row in rows) row.id: row.status};
  return selectedStockItemIds.every((selectedId) => statusById[selectedId] == StockItemStatus.inStock);
}

String describeSelectionCount(int selectedCount) => pluralizeFrench(selectedCount, 'exemplaire sélectionné', 'exemplaires sélectionnés');

String describeRelocationTitle(int selectedCount) => 'Changer de lieu · ${pluralizeFrench(selectedCount, 'exemplaire')}';
