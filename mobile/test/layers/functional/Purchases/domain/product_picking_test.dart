import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/domain/product_picking.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

ProductCandidate candidateOf(CandidateOrigin origin, String label, {String? productType, String? productId}) => ProductCandidate(
      origin: origin,
      label: label,
      imageUrl: null,
      productId: productId,
      draft: ProductDraft(name: label, category: ProductCategory.pokemonSealed, productType: productType),
    );

void main() {
  group('resolveProductPickingStep', () {
    test('starts with the category', () {
      expect(resolveProductPickingStep(const ProductPickingChoices()), ProductPickingStep.category);
    });

    test('asks for the card set of Pokémon and graded cards', () {
      expect(
        resolveProductPickingStep(const ProductPickingChoices(productCategory: ProductCategory.pokemonSealed)),
        ProductPickingStep.cardSet,
      );
      expect(resolveProductPickingStep(const ProductPickingChoices(productCategory: ProductCategory.gradedCard)), ProductPickingStep.cardSet);
      expect(
        resolveProductPickingStep(const ProductPickingChoices(productCategory: ProductCategory.gradedCard, isCardSetSkipped: true)),
        ProductPickingStep.article,
      );
    });

    test('goes straight to the article for the other categories', () {
      expect(resolveProductPickingStep(const ProductPickingChoices(productCategory: ProductCategory.toy)), ProductPickingStep.article);
    });
  });

  group('buildCatalogueSearchQuery', () {
    test('searches the whole category only with a typed text', () {
      const choices = ProductPickingChoices(productCategory: ProductCategory.toy);
      expect(buildCatalogueSearchQuery(choices, '  '), isNull);
      expect(buildCatalogueSearchQuery(choices, ' Lego '), {'category': 'toy', 'q': 'Lego'});
    });

    test('lists the card set even without text', () {
      const choices = ProductPickingChoices(productCategory: ProductCategory.pokemonSealed, cardSetId: 'sv1');
      expect(buildCatalogueSearchQuery(choices, ''), {'category': 'pokemon-sealed', 'set': 'sv1', 'q': ''});
    });

    test('does not search before the article step', () {
      expect(buildCatalogueSearchQuery(const ProductPickingChoices(productCategory: ProductCategory.pokemonSealed), 'etb'), isNull);
    });
  });

  test('labels the search field after the chosen card set', () {
    expect(describeSearchFieldLabel(const ProductPickingChoices(productCategory: ProductCategory.toy)), 'Rechercher un produit');
    expect(
      describeSearchFieldLabel(const ProductPickingChoices(productCategory: ProductCategory.pokemonSealed, cardSetId: 'sv1')),
      'Filtrer les produits de l’extension',
    );
    expect(
      describeSearchFieldLabel(const ProductPickingChoices(productCategory: ProductCategory.gradedCard, cardSetId: 'sv1')),
      'Filtrer par nom ou numéro',
    );
  });

  test('groups candidates by origin in a fixed order and filters the sealed kind', () {
    final candidates = [
      candidateOf(CandidateOrigin.cardmarket, 'Display', productType: 'Display'),
      candidateOf(CandidateOrigin.catalogue, 'ETB', productType: 'ETB', productId: 'p-1'),
      candidateOf(CandidateOrigin.cardmarket, 'ETB Pokémon Center', productType: 'ETB'),
    ];
    final groups = groupCandidatesByOrigin(candidates, null);
    expect([for (final group in groups) group.title], ['Dans votre catalogue', 'Cardmarket']);
    final etbGroups = groupCandidatesByOrigin(candidates, 'ETB');
    expect([for (final group in etbGroups) for (final candidate in group.candidates) candidate.label], ['ETB', 'ETB Pokémon Center']);
    expect(listSealedProductKindOptions(ProductCategory.pokemonSealed, candidates), containsAll(['Display', 'ETB']));
    expect(listSealedProductKindOptions(ProductCategory.toy, candidates), isEmpty);
  });

  test('describes candidates and unavailable sources', () {
    final candidate = candidateOf(CandidateOrigin.cardmarket, 'Display', productType: 'Display');
    expect(describeCandidateSubtitle(candidate, null), 'Display');
    expect(describeCandidateSubtitle(candidate, '3760123456784'), 'Lier ce code-barres à ce produit');
    expect(describeUnavailableSearchSource('tcgdex'), 'TCGdex indisponible');
    expect(describeUnavailableSearchSource('cardmarket'), 'cardmarket indisponible');
  });
}
