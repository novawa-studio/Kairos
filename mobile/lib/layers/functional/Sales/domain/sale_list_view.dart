import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

String describeSoldProducts(List<String> productNames) {
  final soldCountByProductName = <String, int>{};
  for (final productName in productNames) {
    soldCountByProductName[productName] = (soldCountByProductName[productName] ?? 0) + 1;
  }
  return [
    for (final MapEntry(key: productName, value: soldCount) in soldCountByProductName.entries)
      soldCount > 1 ? '$soldCount × $productName' : productName,
  ].join(' · ');
}

String describeSaleCancellation(int soldStockItemCount) {
  final restoredContent =
      soldStockItemCount > 1 ? 'Ses $soldStockItemCount exemplaires repasseront en stock' : 'Son exemplaire repassera en stock';
  return 'Cette vente sera supprimée. $restoredContent et les dettes non soldées liées à cette vente seront supprimées. '
      'L’annulation est refusée si une dette liée est soldée.';
}

String describeSaleHeadline(SaleSummary sale) => '${sale.platform} · ${sale.soldOn}';

String describeSaleProducts(SaleSummary sale) => describeSoldProducts([for (final saleItem in sale.items) saleItem.productName]);

String describeSaleQuantity(SaleSummary sale) => '${sale.items.length} exemplaire(s) · ${formatEuros(sale.totalPriceCents)}';
