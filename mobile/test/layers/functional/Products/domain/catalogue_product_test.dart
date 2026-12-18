import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/sealed_product_kinds.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

void main() {
  test('sends every optional field when saving the eBay settings', () {
    final product = CatalogueProduct.fromJson({
      'id': 'p-1',
      'name': 'ETB',
      'category': 'pokemon-sealed',
      'productType': 'ETB',
      'seriesName': 'Écarlate et Violet',
      'language': 'fr',
      'imageUrl': 'https://images.test/etb.png',
      'cardmarketProductId': 42,
      'tcgdexCardId': null,
      'ebayQuery': 'old query',
      'ebayExcludedKeywords': ['lot'],
    });
    expect(product.category, ProductCategory.pokemonSealed);
    expect(product.buildEbaySettingsChanges(ebayQuery: 'etb fr', ebayExcludedKeywords: const ['vide', 'lot']), {
      'productType': 'ETB',
      'seriesName': 'Écarlate et Violet',
      'language': 'fr',
      'imageUrl': 'https://images.test/etb.png',
      'cardmarketProductId': 42,
      'tcgdexCardId': null,
      'ebayQuery': 'etb fr',
      'ebayExcludedKeywords': ['vide', 'lot'],
    });
  });

  test('reads candidates and their catalogue reference', () {
    final candidates = readProductCandidates([
      {
        'origin': 'cardmarket',
        'label': 'Display',
        'draft': {'name': 'Display', 'category': 'pokemon-sealed', 'productType': 'Display', 'cardmarketProductId': 7},
      },
      {
        'origin': 'catalogue',
        'label': 'ETB',
        'productId': 'p-1',
        'draft': {'name': 'ETB', 'category': 'pokemon-sealed', 'productType': 'ETB'},
      },
    ]);
    expect(candidates.first.catalogueReference, isNull);
    expect(candidates.first.candidateKey, 'cardmarket|7');
    expect(candidates.last.catalogueReference, const ProductReference(id: 'p-1', name: 'ETB', category: ProductCategory.pokemonSealed));
    expect(listSealedProductKinds(candidates), hasLength(2));
    expect(keepSealedProductKind(candidates, 'ETB'), [candidates.last]);
  });
}
