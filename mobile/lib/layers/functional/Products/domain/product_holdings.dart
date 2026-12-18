import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';

String columnKeyOfStockItem(StockItem stockItem) {
  final gradingCompany = stockItem.gradingCompany;
  final grade = stockItem.grade;
  return gradingCompany != null && grade != null ? gradedColumnKey(gradingCompany, grade) : stockItem.condition;
}

class ProductHoldingsSummary extends Equatable {
  const ProductHoldingsSummary({required this.heldCount, required this.heldInColumnCount, required this.averagePurchaseCents});

  final int heldCount;
  final int heldInColumnCount;
  final int? averagePurchaseCents;

  @override
  List<Object?> get props => [heldCount, heldInColumnCount, averagePurchaseCents];
}

ProductHoldingsSummary summarizeProductHoldings(List<StockItem> stockItems, String productId, String? columnKey) {
  final heldItems = stockItems.where((stockItem) => stockItem.productId == productId && stockItem.status.isHeld).toList();
  final heldInColumn = columnKey == null ? const <StockItem>[] : heldItems.where((stockItem) => columnKeyOfStockItem(stockItem) == columnKey).toList();
  final totalPurchaseCents = heldInColumn.fold<int>(0, (total, stockItem) => total + stockItem.allocatedPurchaseCents);
  return ProductHoldingsSummary(
    heldCount: heldItems.length,
    heldInColumnCount: heldInColumn.length,
    averagePurchaseCents: heldInColumn.isEmpty ? null : (totalPurchaseCents / heldInColumn.length).round(),
  );
}

int? computeGainPerItemCents(int? retainedValueCents, int? averagePurchaseCents) =>
    retainedValueCents == null || averagePurchaseCents == null ? null : retainedValueCents - averagePurchaseCents;
