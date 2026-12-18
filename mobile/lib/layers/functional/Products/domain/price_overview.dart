import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';

abstract interface class PricedCondition {
  String get condition;
  String? get gradingCompany;
  String? get grade;
}

int? _readCents(Object? json) => (json as num?)?.toInt();

List<Map<String, dynamic>> _readObjects(Object? json) => [...(json as List<dynamic>? ?? const []).cast<Map<String, dynamic>>()];

class RetainedListing extends Equatable {
  const RetainedListing({
    required this.title,
    required this.priceCents,
    required this.shippingCents,
    required this.sourceCondition,
    required this.url,
    required this.imageUrl,
    required this.observedAt,
    required this.authorName,
    required this.isExcluded,
  });

  factory RetainedListing.fromJson(Map<String, dynamic> json) => RetainedListing(
        title: json['title'] as String? ?? '',
        priceCents: _readCents(json['priceCents']) ?? 0,
        shippingCents: _readCents(json['shippingCents']),
        sourceCondition: json['sourceCondition'] as String?,
        url: json['url'] as String?,
        imageUrl: json['imageUrl'] as String?,
        observedAt: json['observedAt'] as String?,
        authorName: json['authorName'] as String?,
        isExcluded: json['isExcluded'] as bool? ?? false,
      );

  final String title;
  final int priceCents;
  final int? shippingCents;
  final String? sourceCondition;
  final String? url;
  final String? imageUrl;
  final String? observedAt;
  final String? authorName;
  final bool isExcluded;

  @override
  List<Object?> get props => [title, priceCents, shippingCents, sourceCondition, url, imageUrl, observedAt, authorName, isExcluded];
}

class PriceCell extends Equatable implements PricedCondition {
  const PriceCell({
    required this.source,
    required this.condition,
    required this.gradingCompany,
    required this.grade,
    required this.figureCents,
    required this.listingCount,
    required this.observedAt,
    required this.snapshotId,
    required this.isStale,
    required this.listings,
  });

  factory PriceCell.fromJson(Map<String, dynamic> json) => PriceCell(
        source: json['source'] as String,
        condition: json['condition'] as String,
        gradingCompany: json['gradingCompany'] as String?,
        grade: json['grade'] as String?,
        figureCents: _readCents(json['figureCents']) ?? 0,
        listingCount: _readCents(json['listingCount']) ?? 0,
        observedAt: json['observedAt'] as String,
        snapshotId: json['snapshotId'] as String,
        isStale: json['isStale'] as bool? ?? false,
        listings: [for (final listingJson in _readObjects(json['listings'])) RetainedListing.fromJson(listingJson)],
      );

  final String source;
  @override
  final String condition;
  @override
  final String? gradingCompany;
  @override
  final String? grade;
  final int figureCents;
  final int listingCount;
  final String observedAt;
  final String snapshotId;
  final bool isStale;
  final List<RetainedListing> listings;

  @override
  List<Object?> get props => [source, condition, gradingCompany, grade, figureCents, listingCount, observedAt, snapshotId, isStale, listings];
}

class PriceHistoryPoint extends Equatable implements PricedCondition {
  const PriceHistoryPoint({
    required this.source,
    required this.condition,
    required this.gradingCompany,
    required this.grade,
    required this.observedOn,
    required this.observedAt,
    required this.figureCents,
  });

  factory PriceHistoryPoint.fromJson(Map<String, dynamic> json) => PriceHistoryPoint(
        source: json['source'] as String,
        condition: json['condition'] as String,
        gradingCompany: json['gradingCompany'] as String?,
        grade: json['grade'] as String?,
        observedOn: json['observedOn'] as String,
        observedAt: json['observedAt'] as String,
        figureCents: _readCents(json['figureCents']) ?? 0,
      );

  final String source;
  @override
  final String condition;
  @override
  final String? gradingCompany;
  @override
  final String? grade;
  final String observedOn;
  final String observedAt;
  final int figureCents;

  @override
  List<Object?> get props => [source, condition, gradingCompany, grade, observedOn, observedAt, figureCents];
}

class CardReference extends Equatable {
  const CardReference({
    required this.source,
    required this.averageCents,
    required this.trendCents,
    required this.lowCents,
    required this.observedAt,
    required this.snapshotId,
    required this.isStale,
  });

  factory CardReference.fromJson(Map<String, dynamic> json) => CardReference(
        source: json['source'] as String,
        averageCents: _readCents(json['averageCents']),
        trendCents: _readCents(json['trendCents']),
        lowCents: _readCents(json['lowCents']),
        observedAt: json['observedAt'] as String,
        snapshotId: json['snapshotId'] as String,
        isStale: json['isStale'] as bool? ?? false,
      );

  final String source;
  final int? averageCents;
  final int? trendCents;
  final int? lowCents;
  final String observedAt;
  final String snapshotId;
  final bool isStale;

  int? get figureCents => averageCents ?? trendCents ?? lowCents;

  @override
  List<Object?> get props => [source, averageCents, trendCents, lowCents, observedAt, snapshotId, isStale];
}

class RetainedValue extends Equatable implements PricedCondition {
  const RetainedValue({
    required this.condition,
    required this.gradingCompany,
    required this.grade,
    required this.valueCents,
    required this.approximate,
    required this.usedCondition,
  });

  factory RetainedValue.fromJson(Map<String, dynamic> json) => RetainedValue(
        condition: json['condition'] as String,
        gradingCompany: json['gradingCompany'] as String?,
        grade: json['grade'] as String?,
        valueCents: _readCents(json['valueCents']),
        approximate: json['approximate'] as bool? ?? false,
        usedCondition: json['usedCondition'] as String?,
      );

  @override
  final String condition;
  @override
  final String? gradingCompany;
  @override
  final String? grade;
  final int? valueCents;
  final bool approximate;
  final String? usedCondition;

  @override
  List<Object?> get props => [condition, gradingCompany, grade, valueCents, approximate, usedCondition];
}

class ProductPriceOverview extends Equatable {
  const ProductPriceOverview({
    required this.retainedValues,
    required this.cells,
    required this.history,
    required this.cardReferences,
    required this.lastRefreshedAt,
    required this.excludedListingUrls,
    required this.isRefreshPending,
  });

  factory ProductPriceOverview.fromJson(Map<String, dynamic> json) => ProductPriceOverview(
        retainedValues: [for (final valueJson in _readObjects(json['retainedValues'])) RetainedValue.fromJson(valueJson)],
        cells: [for (final cellJson in _readObjects(json['bySourceAndCondition'])) PriceCell.fromJson(cellJson)],
        history: [for (final pointJson in _readObjects(json['history'])) PriceHistoryPoint.fromJson(pointJson)],
        cardReferences: [for (final referenceJson in _readObjects(json['cardReferences'])) CardReference.fromJson(referenceJson)],
        lastRefreshedAt: json['lastRefreshedAt'] as String?,
        excludedListingUrls: readStringList(json['excludedListingUrls']),
        isRefreshPending: json['isRefreshPending'] as bool? ?? false,
      );

  final List<RetainedValue> retainedValues;
  final List<PriceCell> cells;
  final List<PriceHistoryPoint> history;
  final List<CardReference> cardReferences;
  final String? lastRefreshedAt;
  final List<String> excludedListingUrls;
  final bool isRefreshPending;

  @override
  List<Object?> get props => [retainedValues, cells, history, cardReferences, lastRefreshedAt, excludedListingUrls, isRefreshPending];
}

class UnavailablePriceSource extends Equatable {
  const UnavailablePriceSource({required this.source, required this.kind});

  factory UnavailablePriceSource.fromJson(Map<String, dynamic> json) =>
      UnavailablePriceSource(source: json['source'] as String, kind: json['kind'] as String? ?? 'error');

  final String source;
  final String kind;

  @override
  List<Object> get props => [source, kind];
}

List<UnavailablePriceSource> readUnavailablePriceSources(Object? json) =>
    [for (final sourceJson in _readObjects(json)) UnavailablePriceSource.fromJson(sourceJson)];
