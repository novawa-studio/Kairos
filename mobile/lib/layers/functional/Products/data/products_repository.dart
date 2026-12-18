import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class ProductsRepository {
  const ProductsRepository(this._api);

  final KairosApi _api;

  String _productPath(String productId) => '/api/products/${Uri.encodeComponent(productId)}';

  Future<CatalogueProduct> fetchProduct(String productId) async =>
      CatalogueProduct.fromJson(await _api.getJson(_productPath(productId)) as Map<String, dynamic>);

  Future<ProductPriceOverview> fetchPriceOverview(String productId) async =>
      ProductPriceOverview.fromJson(await _api.getJson('${_productPath(productId)}/prices') as Map<String, dynamic>);

  Future<List<StockItem>> fetchHoldings(String productId) async {
    final stockItemsJson = await _api.getJson('/api/stock-items', query: {'productId': productId}) as List<dynamic>;
    return [for (final stockItemJson in stockItemsJson) StockItem.fromJson(stockItemJson as Map<String, dynamic>)];
  }

  Future<List<UnavailablePriceSource>> refreshPrices(String productId) async {
    final refreshJson = await _api.postJson('${_productPath(productId)}/refresh-prices') as Map<String, dynamic>?;
    return readUnavailablePriceSources(refreshJson?['unavailableSources']);
  }

  Future<void> saveManualPrice(String productId, Map<String, Object?> manualPriceBody) =>
      _api.postJson('${_productPath(productId)}/manual-prices', manualPriceBody);

  Future<void> excludeListing(String productId, String listingUrl) =>
      _api.postJson('${_productPath(productId)}/excluded-listings', {'url': listingUrl});

  Future<void> restoreListing(String productId, String listingUrl) =>
      _api.delete('${_productPath(productId)}/excluded-listings', body: {'url': listingUrl});

  Future<CatalogueProduct> saveEbaySettings(CatalogueProduct product, {required String? ebayQuery, required List<String> ebayExcludedKeywords}) async {
    final changes = product.buildEbaySettingsChanges(ebayQuery: ebayQuery, ebayExcludedKeywords: ebayExcludedKeywords);
    return CatalogueProduct.fromJson(await _api.patchJson(_productPath(product.id), changes) as Map<String, dynamic>);
  }
}
