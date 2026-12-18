import '../../../../support/kairos_test_harness.dart';

const String productPath = '/api/products/p-1';

const Map<String, Object?> productJson = {
  'id': 'p-1',
  'name': 'ETB Évolutions prismatiques',
  'category': 'pokemon-sealed',
  'productType': 'ETB',
  'seriesName': 'Écarlate et Violet',
  'language': 'fr',
  'imageUrl': null,
  'cardmarketProductId': 42,
  'tcgdexCardId': null,
  'ebayQuery': null,
  'ebayExcludedKeywords': ['lot'],
};

Map<String, Object?> priceCellJson(String source, int figureCents, String snapshotId, {List<Map<String, Object?>> listings = const []}) => {
      'source': source,
      'condition': 'sealed-new',
      'gradingCompany': null,
      'grade': null,
      'figureCents': figureCents,
      'listingCount': listings.length,
      'observedAt': '2026-12-10T10:00:00Z',
      'snapshotId': snapshotId,
      'isStale': false,
      'listings': listings,
    };

final Map<String, Object?> pricesJson = {
  'retainedValues': [
    {'condition': 'sealed-new', 'gradingCompany': null, 'grade': null, 'valueCents': 6000, 'approximate': false, 'usedCondition': 'sealed-new'},
    {'condition': 'opened-complete', 'gradingCompany': null, 'grade': null, 'valueCents': 3000, 'approximate': true, 'usedCondition': 'sealed-new'},
  ],
  'bySourceAndCondition': [
    priceCellJson('ebay', 6000, 'snapshot-ebay', listings: [
      {
        'title': 'ETB neuve',
        'priceCents': 6000,
        'shippingCents': 500,
        'sourceCondition': 'Neuf',
        'url': 'https://www.ebay.fr/itm/1',
        'imageUrl': null,
        'observedAt': '2026-12-10T10:00:00Z',
        'authorName': null,
        'isExcluded': false,
      },
    ]),
    priceCellJson('cardmarket', 5500, 'snapshot-cardmarket'),
  ],
  'history': [
    {'source': 'ebay', 'condition': 'sealed-new', 'observedOn': '2026-12-09', 'observedAt': '2026-12-09T10:00:00Z', 'figureCents': 5800},
    {'source': 'ebay', 'condition': 'sealed-new', 'observedOn': '2026-12-10', 'observedAt': '2026-12-10T10:00:00Z', 'figureCents': 6000},
  ],
  'cardReferences': const [],
  'lastRefreshedAt': '2026-12-10T10:00:00Z',
  'excludedListingUrls': const [],
  'isRefreshPending': false,
};

Map<String, Object?> stockItemJson(String id, int allocatedPurchaseCents) => {
      'id': id,
      'productId': 'p-1',
      'purchaseId': 'purchase-1',
      'condition': 'sealed-new',
      'allocatedPurchaseCents': allocatedPurchaseCents,
      'status': 'in-stock',
      'createdAt': '2026-12-01T10:00:00Z',
    };

Object? answerProductRequests(RecordedRequest request) => switch ((request.method, request.path)) {
      ('GET', productPath) => productJson,
      ('GET', '$productPath/prices') => pricesJson,
      ('GET', '/api/stock-items') => [stockItemJson('item-1', 5000), stockItemJson('item-2', 4000)],
      _ => const FakeApiResponse(404, 'Introuvable'),
    };
