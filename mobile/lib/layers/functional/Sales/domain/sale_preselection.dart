const String salePreselectionQueryParameter = 'exemplaires';

String buildSaleCreationPath(List<String> stockItemIds) =>
    '/ventes/nouvelle?$salePreselectionQueryParameter=${stockItemIds.map(Uri.encodeComponent).join(',')}';

List<String> readPreselectedStockItemIds(String? queryValue, Iterable<String> inStockItemIds) {
  if (queryValue == null) {
    return const [];
  }
  final inStockIds = inStockItemIds.toSet();
  final requestedIds = <String>{for (final requestedId in queryValue.split(',')) requestedId.trim()};
  return [for (final requestedId in requestedIds) if (inStockIds.contains(requestedId)) requestedId];
}
