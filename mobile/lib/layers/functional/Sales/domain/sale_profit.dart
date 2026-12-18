int computeSaleNetCents({
  required int totalPriceCents,
  required int platformFeesCents,
  required int packagingCostCents,
  required bool isShippingIncluded,
  required int shippingCostCents,
}) =>
    totalPriceCents - platformFeesCents - packagingCostCents - (isShippingIncluded ? shippingCostCents : 0);

List<int> allocateCents(int totalCents, List<int> weights) {
  if (weights.isEmpty) {
    throw ArgumentError.value(weights, 'weights', 'allocateCents needs at least one weight');
  }
  if (totalCents < 0) {
    throw ArgumentError.value(totalCents, 'totalCents', 'allocateCents needs a non-negative total');
  }
  final weightSum = weights.fold(0, (sum, weight) => sum + weight);
  final effectiveWeights = weightSum == 0 ? [for (final _ in weights) 1] : weights;
  final effectiveSum = weightSum == 0 ? weights.length : weightSum;
  final shares = [for (final weight in effectiveWeights) (totalCents * weight) ~/ effectiveSum];
  final remainderOrder = [for (final (index, weight) in effectiveWeights.indexed) (index: index, remainder: (totalCents * weight) % effectiveSum)]
    ..sort((first, second) {
      final remainderOrder = second.remainder.compareTo(first.remainder);
      return remainderOrder != 0 ? remainderOrder : first.index.compareTo(second.index);
    });
  final leftoverCents = totalCents - shares.fold(0, (sum, share) => sum + share);
  for (var position = 0; position < leftoverCents; position++) {
    shares[remainderOrder[position].index] += 1;
  }
  return shares;
}

List<int> allocateSaleNetCents(int saleNetCents, List<int> weights) => saleNetCents < 0
    ? [for (final share in allocateCents(-saleNetCents, weights)) -share]
    : allocateCents(saleNetCents, weights);

int computePreviewNetProfitCents(int saleNetCents, List<int> purchaseCostsCents) {
  if (purchaseCostsCents.isEmpty) {
    return 0;
  }
  final allocatedSaleCents = allocateSaleNetCents(saleNetCents, purchaseCostsCents).fold(0, (sum, share) => sum + share);
  return allocatedSaleCents - purchaseCostsCents.fold(0, (sum, purchaseCost) => sum + purchaseCost);
}
