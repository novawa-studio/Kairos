import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

class StockProductGroup extends Equatable {
  const StockProductGroup({
    required this.productId,
    required this.productName,
    required this.productCategory,
    required this.productImageUrl,
    required this.conditionTone,
    required this.conditionText,
    required this.locationText,
    required this.statusText,
    required this.cardStatusText,
    required this.purchasePriceCents,
    required this.valueDescription,
    required this.units,
  });

  final String productId;
  final String productName;
  final ProductCategory productCategory;
  final String? productImageUrl;
  final ConditionChipTone conditionTone;
  final String conditionText;
  final String locationText;
  final String statusText;
  final String? cardStatusText;
  final int purchasePriceCents;
  final StockItemValueDescription valueDescription;
  final List<StockItemListRow> units;

  List<String> get unitIds => [for (final unit in units) unit.id];

  @override
  List<Object?> get props => [
        productId, productName, productCategory, productImageUrl, conditionTone, conditionText, locationText, statusText,
        cardStatusText, purchasePriceCents, valueDescription, units,
      ];
}

String describeGroupStatus(List<StockItemStatus> statuses) {
  final presentStatuses = StockItemStatus.values.where(statuses.contains).toList();
  if (presentStatuses.length == 1) {
    return presentStatuses.single.label;
  }
  return presentStatuses.map((status) => '${statuses.where((unitStatus) => unitStatus == status).length} ${status.label}').join(' · ');
}

StockItemValueDescription summarizeGroupValue(List<StockItemValueDescription> unitDescriptions) {
  final heldDescriptions = unitDescriptions.where((description) => description.state != StockItemValueState.notApplicable).toList();
  if (heldDescriptions.isEmpty) {
    return const StockItemValueDescription.notApplicable();
  }
  if (heldDescriptions.length == 1) {
    return heldDescriptions.single;
  }
  if (heldDescriptions.any((description) => description.state == StockItemValueState.noPrice)) {
    return const StockItemValueDescription.noPrice();
  }
  final approximateCount = heldDescriptions.where((description) => description.isApproximate).length;
  return StockItemValueDescription(
    state: StockItemValueState.valued,
    valueCents: heldDescriptions.fold<int>(0, (sum, description) => sum + (description.valueCents ?? 0)),
    gainCents: heldDescriptions.fold<int>(0, (sum, description) => sum + (description.gainCents ?? 0)),
    isApproximate: approximateCount > 0,
    approximateTooltip: approximateCount > 0
        ? '${pluralizeFrench(approximateCount, 'exemplaire estimé', 'exemplaires estimés')} à partir d’un autre état'
        : null,
  );
}

String _describeDistinct(Iterable<String> texts, String singular, String plural) {
  final distinctTexts = texts.toSet();
  return distinctTexts.length == 1 ? distinctTexts.single : pluralizeFrench(distinctTexts.length, singular, plural);
}

StockProductGroup _groupOf(List<StockItemListRow> units) {
  final firstUnit = units.first;
  final statuses = [for (final unit in units) unit.status];
  return StockProductGroup(
    productId: firstUnit.productId,
    productName: firstUnit.productName,
    productCategory: firstUnit.productCategory,
    productImageUrl: firstUnit.productImageUrl,
    conditionTone: firstUnit.conditionTone,
    conditionText: _describeDistinct(units.map((unit) => unit.conditionText), 'état', 'états'),
    locationText: _describeDistinct(units.map((unit) => unit.locationText), 'lieu', 'lieux'),
    statusText: describeGroupStatus(statuses),
    cardStatusText: statuses.every((status) => status == StockItemStatus.inStock) ? null : describeGroupStatus(statuses),
    purchasePriceCents: units.fold(0, (sum, unit) => sum + unit.purchasePriceCents),
    valueDescription: summarizeGroupValue([for (final unit in units) unit.valueDescription]),
    units: units,
  );
}

List<StockProductGroup> groupStockRowsByProduct(List<StockItemListRow> sortedRows) {
  final unitsByProductId = <String, List<StockItemListRow>>{};
  for (final row in sortedRows) {
    unitsByProductId.putIfAbsent(row.productId, () => []).add(row);
  }
  return [for (final units in unitsByProductId.values) _groupOf(units)];
}
