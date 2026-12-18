import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

class StockListFilters extends Equatable {
  const StockListFilters({this.search = '', this.status, this.category, this.locationId});

  factory StockListFilters.fromQueryParameters(Map<String, String> queryParameters) {
    final statusCode = queryParameters['status'];
    final categoryCode = queryParameters['category'];
    return StockListFilters(
      search: queryParameters['search'] ?? '',
      status: StockItemStatus.values.where((status) => status.code == statusCode).firstOrNull,
      category: ProductCategory.values.where((category) => category.code == categoryCode).firstOrNull,
      locationId: queryParameters['locationId'],
    );
  }

  final String search;
  final StockItemStatus? status;
  final ProductCategory? category;
  final String? locationId;

  StockListFilters copyWith({
    String? search,
    StockItemStatus? Function()? status,
    ProductCategory? Function()? category,
    String? Function()? locationId,
  }) =>
      StockListFilters(
        search: search ?? this.search,
        status: status == null ? this.status : status(),
        category: category == null ? this.category : category(),
        locationId: locationId == null ? this.locationId : locationId(),
      );

  Map<String, Object?> toQuery() => {
        'status': status?.code,
        'category': category?.code,
        'locationId': locationId,
        'search': search.trim().isEmpty ? null : search.trim(),
      };

  @override
  List<Object?> get props => [search, status, category, locationId];
}

enum StockSortKey {
  recent('Ordre d’ajout'),
  gain('Plus-value'),
  estimatedValue('Valeur estimée'),
  name('Nom');

  const StockSortKey(this.label);

  final String label;
}

enum StockListMode {
  byProduct('by-product', 'Par produit'),
  byUnit('by-unit', 'Par exemplaire');

  const StockListMode(this.code, this.label);

  final String code;
  final String label;

  static StockListMode fromCode(String? code) => values.firstWhere((listMode) => listMode.code == code, orElse: () => byProduct);
}

class StockItemListRow extends Equatable {
  const StockItemListRow({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productCategory,
    required this.productImageUrl,
    required this.status,
    required this.conditionText,
    required this.conditionTone,
    required this.locationText,
    required this.purchasedOnText,
    required this.purchasePriceCents,
    required this.valueDescription,
  });

  final String id;
  final String productId;
  final String productName;
  final ProductCategory productCategory;
  final String? productImageUrl;
  final StockItemStatus status;
  final String conditionText;
  final ConditionChipTone conditionTone;
  final String locationText;
  final String purchasedOnText;
  final int purchasePriceCents;
  final StockItemValueDescription valueDescription;

  String get statusText => status.label;

  String? get cardStatusText => status == StockItemStatus.inStock ? null : status.label;

  int? get valueCents => valueDescription.valueCents;

  int? get gainCents => valueDescription.gainCents;

  @override
  List<Object?> get props => [
        id, productId, productName, productCategory, productImageUrl, status, conditionText, conditionTone, locationText,
        purchasedOnText, purchasePriceCents, valueDescription,
      ];
}

List<StockItemListRow> buildStockItemListRows(
  List<StockItem> stockItems,
  Map<String, StockItemValuation> valuationsByStockItemId,
  Map<String, String> locationLabelById,
) =>
    [
      for (final stockItem in stockItems)
        StockItemListRow(
          id: stockItem.id,
          productId: stockItem.productId,
          productName: stockItem.productName,
          productCategory: stockItem.productCategory,
          productImageUrl: stockItem.productImageUrl,
          status: stockItem.status,
          conditionText: describeStockItemCondition(stockItem.condition, stockItem.gradingCompany, stockItem.grade),
          conditionTone: conditionChipToneOf(stockItem.productCategory),
          locationText: stockItem.locationId == null ? '—' : (locationLabelById[stockItem.locationId] ?? '—'),
          purchasedOnText: formatCalendarDate(stockItem.purchasedOn),
          purchasePriceCents: stockItem.allocatedPurchaseCents,
          valueDescription: describeStockItemValue(
            valuationsByStockItemId[stockItem.id],
            stockItem.allocatedPurchaseCents,
            isHeld: stockItem.status.isHeld,
          ),
        ),
    ];

int _compareDescendingNullsLast(int? left, int? right) {
  if (left == null && right == null) return 0;
  if (left == null) return 1;
  if (right == null) return -1;
  return right.compareTo(left);
}

List<StockItemListRow> sortStockItemListRows(List<StockItemListRow> rows, StockSortKey sortKey) => switch (sortKey) {
      StockSortKey.recent => List.of(rows),
      StockSortKey.gain => sortStably(rows, (left, right) => _compareDescendingNullsLast(left.gainCents, right.gainCents)),
      StockSortKey.estimatedValue => sortStably(rows, (left, right) => _compareDescendingNullsLast(left.valueCents, right.valueCents)),
      StockSortKey.name => sortStably(rows, (left, right) => compareFrenchText(left.productName, right.productName)),
    };

String describeUnpricedCount(int unpricedCount) => '$unpricedCount sans prix, ${unpricedCount > 1 ? 'non comptés' : 'non compté'}';

String? summarizeStockList(List<StockItemListRow> rows) {
  final heldRows = rows.where((row) => row.valueDescription.state != StockItemValueState.notApplicable).toList();
  if (heldRows.isEmpty) {
    return null;
  }
  final pricedRows = heldRows.where((row) => row.valueCents != null);
  final unpricedCount = heldRows.where((row) => row.valueDescription.state == StockItemValueState.noPrice).length;
  final valuedCents = pricedRows.fold(0, (sum, row) => sum + row.valueCents!);
  final valuedCostCents = pricedRows.fold(0, (sum, row) => sum + row.purchasePriceCents);
  return [
    pluralizeFrench(heldRows.length, 'exemplaire'),
    'valeur ${formatEuros(valuedCents)} pour ${formatEuros(valuedCostCents)} investis',
    if (unpricedCount > 0) describeUnpricedCount(unpricedCount),
  ].join(' · ');
}

String describeQueuedPriceRefresh(int queuedProductCount) => switch (queuedProductCount) {
      0 => 'Aucun produit à relever.',
      1 => '1 produit programmé',
      _ => '$queuedProductCount produits programmés',
    };
