List<int> allocateCents(int totalCents, List<int> weights) {
  if (weights.isEmpty) {
    throw RangeError('allocateCents needs at least one weight');
  }
  if (totalCents < 0) {
    throw RangeError('allocateCents needs a non-negative total');
  }
  final weightSum = weights.fold<int>(0, (sum, weight) => sum + weight);
  final effectiveWeights = weightSum == 0 ? [for (final _ in weights) 1] : weights;
  final effectiveSum = weightSum == 0 ? weights.length : weightSum;
  final shares = [for (final weight in effectiveWeights) (totalCents * weight) ~/ effectiveSum];
  final remainders = [for (final (index, weight) in effectiveWeights.indexed) (index: index, remainder: (totalCents * weight) % effectiveSum)];
  remainders.sort((left, right) {
    final remainderOrder = right.remainder.compareTo(left.remainder);
    return remainderOrder != 0 ? remainderOrder : left.index.compareTo(right.index);
  });
  final leftover = totalCents - shares.fold<int>(0, (sum, share) => sum + share);
  for (var position = 0; position < leftover; position++) {
    shares[remainders[position].index] += 1;
  }
  return shares;
}
