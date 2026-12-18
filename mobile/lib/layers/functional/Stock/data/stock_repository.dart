import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item_detail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class StockRepository {
  const StockRepository(this._api);

  final KairosApi _api;

  Future<List<StockItem>> listStockItems(StockListFilters filters) async => [
        for (final stockItemJson in await _api.getJson('/api/stock-items', query: filters.toQuery()) as List<dynamic>)
          StockItem.fromJson(stockItemJson as Map<String, dynamic>),
      ];

  Future<StockItem> fetchStockItem(String stockItemId) async =>
      StockItem.fromJson(await _api.getJson('/api/stock-items/$stockItemId') as Map<String, dynamic>);

  Future<List<String>> listGradingCompanies() async =>
      [for (final gradingCompany in await _api.getJson('/api/stock-items/grading-companies') as List<dynamic>) gradingCompany as String];

  Future<void> updateStockItem(String stockItemId, Map<String, Object?> changes) => _api.patchJson('/api/stock-items/$stockItemId', changes);

  Future<void> relocateStockItems(List<String> stockItemIds, String? locationId) =>
      _api.patchJson('/api/stock-items', {'stockItemIds': stockItemIds, 'locationId': locationId});

  Future<void> receiveStockItem(String stockItemId, String receivedOn) =>
      _api.postJson('/api/stock-items/$stockItemId/receive', {'receivedOn': receivedOn});

  Future<void> cancelPurchase(String purchaseId) => _api.delete('/api/purchases/$purchaseId');

  Future<int> refreshPrices() async =>
      ((await _api.postJson('/api/stock/refresh-prices') as Map<String, dynamic>)['queuedProductCount'] as num? ?? 0).toInt();

  Future<StockValueOverview> fetchStockValue() async =>
      StockValueOverview.fromJson(await _api.getJson('/api/stock/value') as Map<String, dynamic>);

  Future<List<CatalogueChange>> listProductChanges(String productId) async => [
        for (final changeJson in await _api.getJson('/api/products/$productId/changes') as List<dynamic>)
          CatalogueChange.fromJson(changeJson as Map<String, dynamic>),
      ];
}
