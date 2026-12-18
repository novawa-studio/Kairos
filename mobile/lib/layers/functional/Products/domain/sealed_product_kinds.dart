import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';

const List<String> sealedProductKinds = [
  'ETB',
  'Display',
  'Booster',
  'Coffret',
  'Pokébox',
  'Blister',
  'Deck',
  'Kit du dresseur',
  'Pièce',
  'Lot',
  'Autre',
];

int sealedProductKindRank(String? productType) {
  final kindPosition = sealedProductKinds.indexOf(productType ?? '');
  return kindPosition == -1 ? sealedProductKinds.length : kindPosition;
}

List<String> listSealedProductKinds(List<ProductCandidate> candidates) {
  final distinctKinds = <String>{
    for (final candidate in candidates)
      if (candidate.draft.productType case final productType? when productType.isNotEmpty) productType,
  }.toList();
  distinctKinds.sort((firstKind, secondKind) => sealedProductKindRank(firstKind) - sealedProductKindRank(secondKind));
  return distinctKinds;
}

List<ProductCandidate> keepSealedProductKind(List<ProductCandidate> candidates, String? sealedProductKind) => sealedProductKind == null
    ? candidates
    : candidates.where((candidate) => candidate.draft.productType == sealedProductKind).toList();
