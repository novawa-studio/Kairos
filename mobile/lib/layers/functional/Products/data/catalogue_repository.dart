import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_search.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class CatalogueRepository {
  CatalogueRepository(this._api);

  final KairosApi _api;
  final Map<ProductCategory, List<CardSetChoice>> _cardSetChoicesByCategory = {};

  Future<List<CardSetChoice>> listCardSets(ProductCategory category) async {
    final cachedChoices = _cardSetChoicesByCategory[category];
    if (cachedChoices != null) {
      return cachedChoices;
    }
    final loadedChoices = category == ProductCategory.pokemonSealed
        ? [
            for (final setJson in await _api.getJson('/api/catalogue/card-sets', query: {'category': category.code}) as List<dynamic>)
              CardSetChoice.fromSealedSetJson(setJson as Map<String, dynamic>),
          ]
        : [
            for (final setJson in await _api.getJson('/api/catalogue/card-sets') as List<dynamic>)
              CardSetChoice.fromCardSetJson(setJson as Map<String, dynamic>),
          ];
    _cardSetChoicesByCategory[category] = loadedChoices;
    return loadedChoices;
  }

  Future<CatalogueSearchOutcome> search(Map<String, String> searchQuery) async =>
      CatalogueSearchOutcome.fromJson(await _api.getJson('/api/catalogue/search', query: searchQuery) as Map<String, dynamic>);

  Future<ProductReference> createProduct(Map<String, Object?> productDraft) async =>
      ProductReference.fromProductJson(await _api.postJson('/api/products', productDraft) as Map<String, dynamic>);
}
