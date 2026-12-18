import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

class SaleStockGroup extends Equatable {
  const SaleStockGroup({required this.groupKey, required this.title, required this.stockItemIds});

  final String groupKey;
  final String title;
  final List<String> stockItemIds;

  @override
  List<Object> get props => [groupKey, title, stockItemIds];
}

class ChosenSaleStockGroup extends Equatable {
  const ChosenSaleStockGroup({required this.group, required this.selectedCount});

  final SaleStockGroup group;
  final int selectedCount;

  bool get canRemoveUnit => selectedCount > 1;

  bool get canAddUnit => selectedCount < group.stockItemIds.length;

  @override
  List<Object> get props => [group, selectedCount];
}

class PickableSaleStockGroup extends Equatable {
  const PickableSaleStockGroup({required this.group, required this.remainingCount});

  final SaleStockGroup group;
  final int remainingCount;

  String get subtitle => '$remainingCount en stock';

  @override
  List<Object> get props => [group, remainingCount];
}

bool _isGradedUnit(StockItem stockItem) => stockItem.gradingCompany != null && stockItem.grade != null;

String _groupKeyOf(StockItem stockItem) => _isGradedUnit(stockItem) ? 'unit|${stockItem.id}' : '${stockItem.productId}|${stockItem.condition}';

String _groupTitleOf(StockItem stockItem) {
  final conditionTitle = describeStockItemCondition(stockItem.condition, stockItem.gradingCompany, stockItem.grade);
  final certificateTitle = _isGradedUnit(stockItem) && stockItem.certificateNumber != null ? ' · n° ${stockItem.certificateNumber}' : '';
  return '${stockItem.productName} · $conditionTitle$certificateTitle';
}

int _compareOldestFirst(StockItem left, StockItem right) {
  final purchaseOrder = left.purchasedOn.compareTo(right.purchasedOn);
  if (purchaseOrder != 0) return purchaseOrder;
  final creationOrder = left.createdAt.compareTo(right.createdAt);
  return creationOrder != 0 ? creationOrder : left.id.compareTo(right.id);
}

List<SaleStockGroup> groupStockItemsForSale(List<StockItem> stockItems) {
  final titleByKey = <String, String>{};
  final stockItemIdsByKey = <String, List<String>>{};
  for (final stockItem in sortStably(stockItems, _compareOldestFirst)) {
    final groupKey = _groupKeyOf(stockItem);
    titleByKey.putIfAbsent(groupKey, () => _groupTitleOf(stockItem));
    stockItemIdsByKey.putIfAbsent(groupKey, () => []).add(stockItem.id);
  }
  final groups = [
    for (final MapEntry(key: groupKey, value: stockItemIds) in stockItemIdsByKey.entries)
      SaleStockGroup(groupKey: groupKey, title: titleByKey[groupKey]!, stockItemIds: stockItemIds),
  ];
  return sortStably(groups, (left, right) => compareFrenchText(left.title, right.title));
}

List<String> addOldestUnitOfGroup(List<String> selectedStockItemIds, SaleStockGroup group) {
  final oldestUnselectedId = group.stockItemIds.where((stockItemId) => !selectedStockItemIds.contains(stockItemId)).firstOrNull;
  return oldestUnselectedId == null ? selectedStockItemIds : [...selectedStockItemIds, oldestUnselectedId];
}

List<String> removeLatestUnitOfGroup(List<String> selectedStockItemIds, SaleStockGroup group) {
  final latestSelectedIndex = selectedStockItemIds.lastIndexWhere(group.stockItemIds.contains);
  return latestSelectedIndex == -1
      ? selectedStockItemIds
      : [for (final (selectedIndex, stockItemId) in selectedStockItemIds.indexed) if (selectedIndex != latestSelectedIndex) stockItemId];
}

List<String> removeAllUnitsOfGroup(List<String> selectedStockItemIds, SaleStockGroup group) =>
    [for (final stockItemId in selectedStockItemIds) if (!group.stockItemIds.contains(stockItemId)) stockItemId];

List<ChosenSaleStockGroup> listChosenSaleStockGroups(List<SaleStockGroup> groups, List<String> selectedStockItemIds) {
  final groupByStockItemId = {for (final group in groups) for (final stockItemId in group.stockItemIds) stockItemId: group};
  final selectedCountByGroup = <SaleStockGroup, int>{};
  for (final stockItemId in selectedStockItemIds) {
    final group = groupByStockItemId[stockItemId];
    if (group != null) {
      selectedCountByGroup[group] = (selectedCountByGroup[group] ?? 0) + 1;
    }
  }
  return [
    for (final MapEntry(key: group, value: selectedCount) in selectedCountByGroup.entries)
      ChosenSaleStockGroup(group: group, selectedCount: selectedCount),
  ];
}

List<PickableSaleStockGroup> listPickableSaleStockGroups(List<SaleStockGroup> groups, List<String> selectedStockItemIds) => [
      for (final group in groups)
        if (group.stockItemIds.where((stockItemId) => !selectedStockItemIds.contains(stockItemId)).length case final remainingCount
            when remainingCount > 0)
          PickableSaleStockGroup(group: group, remainingCount: remainingCount),
    ];
