import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/sealed_product_kinds.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

enum ProductPickingStep { category, cardSet, article }

class ProductPickingChoices extends Equatable {
  const ProductPickingChoices({this.productCategory, this.cardSetId, this.isCardSetSkipped = false});

  final ProductCategory? productCategory;
  final String? cardSetId;
  final bool isCardSetSkipped;

  @override
  List<Object?> get props => [productCategory, cardSetId, isCardSetSkipped];
}

bool categoryUsesCardSets(ProductCategory productCategory) =>
    productCategory == ProductCategory.pokemonSealed || productCategory == ProductCategory.gradedCard;

ProductPickingStep resolveProductPickingStep(ProductPickingChoices choices) {
  final productCategory = choices.productCategory;
  if (productCategory == null) {
    return ProductPickingStep.category;
  }
  if (categoryUsesCardSets(productCategory) && choices.cardSetId == null && !choices.isCardSetSkipped) {
    return ProductPickingStep.cardSet;
  }
  return ProductPickingStep.article;
}

Map<String, String>? buildCatalogueSearchQuery(ProductPickingChoices choices, String searchText) {
  final productCategory = choices.productCategory;
  if (productCategory == null || resolveProductPickingStep(choices) != ProductPickingStep.article) {
    return null;
  }
  final trimmedText = searchText.trim();
  final cardSetId = choices.cardSetId;
  if (cardSetId != null) {
    return {'category': productCategory.code, 'set': cardSetId, 'q': trimmedText};
  }
  return trimmedText.isEmpty ? null : {'category': productCategory.code, 'q': trimmedText};
}

String describeSearchFieldLabel(ProductPickingChoices choices) {
  if (choices.cardSetId == null) {
    return 'Rechercher un produit';
  }
  return choices.productCategory == ProductCategory.pokemonSealed ? 'Filtrer les produits de l’extension' : 'Filtrer par nom ou numéro';
}

String describeCandidateSubtitle(ProductCandidate candidate, String? pendingBarcode) =>
    pendingBarcode != null ? 'Lier ce code-barres à ce produit' : candidate.draft.productType ?? candidate.draft.category.label;

String describeUnavailableSearchSource(String sourceName) => sourceName == 'tcgdex' ? 'TCGdex indisponible' : '$sourceName indisponible';

class CandidateGroup extends Equatable {
  const CandidateGroup({required this.origin, required this.candidates});

  final CandidateOrigin origin;
  final List<ProductCandidate> candidates;

  String get title => origin.groupTitle;

  @override
  List<Object> get props => [origin, candidates];
}

List<CandidateGroup> groupCandidatesByOrigin(List<ProductCandidate> candidates, String? sealedProductKind) {
  final shownCandidates = keepSealedProductKind(candidates, sealedProductKind);
  return [
    for (final origin in CandidateOrigin.values)
      if (shownCandidates.where((candidate) => candidate.origin == origin).toList() case final originCandidates when originCandidates.isNotEmpty)
        CandidateGroup(origin: origin, candidates: originCandidates),
  ];
}

List<String> listSealedProductKindOptions(ProductCategory? productCategory, List<ProductCandidate> candidates) =>
    productCategory == ProductCategory.pokemonSealed ? listSealedProductKinds(candidates) : const [];
