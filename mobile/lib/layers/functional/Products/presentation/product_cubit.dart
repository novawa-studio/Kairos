import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/data/products_repository.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/price_history_chart.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/functional/Products/domain/product_holdings.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

enum ProductLoadStatus { loading, loaded, notFound, failed }

const int _notFoundStatusCode = 404;
const int _tooManyRequestsStatusCode = 429;

class ProductState extends Equatable {
  const ProductState({
    this.loadStatus = ProductLoadStatus.loading,
    this.loadFailureMessage,
    this.product,
    this.overview,
    this.holdings = const [],
    this.selectedColumnKey,
    this.errorMessage,
    this.refreshMessage,
    this.isRefreshing = false,
    this.isBusy = false,
  });

  final ProductLoadStatus loadStatus;
  final String? loadFailureMessage;
  final CatalogueProduct? product;
  final ProductPriceOverview? overview;
  final List<StockItem> holdings;
  final String? selectedColumnKey;
  final String? errorMessage;
  final String? refreshMessage;
  final bool isRefreshing;
  final bool isBusy;

  List<PriceCell> get cells => overview?.cells ?? const [];

  List<PriceColumn> get columns => product == null ? const [] : buildPriceColumns(product!.category, cells);

  List<PriceRow> get rows => buildPriceRows(cells, columns);

  PriceColumn? get selectedColumn {
    for (final column in columns) {
      if (column.key == selectedColumnKey) return column;
    }
    return null;
  }

  int get selectedColumnIndex => columns.indexWhere((column) => column.key == selectedColumnKey);

  RetainedValue? get retainedValue => findRetainedValue(overview?.retainedValues ?? const [], selectedColumn);

  RetainedValueDescription get retainedValueDescription => describeRetainedValue(retainedValue);

  String? get highlightedSnapshotId => findRetainedCellSnapshotId(rows, selectedColumnIndex, retainedValue);

  List<PriceChartSeries> get chartSeries => buildHistoryChartSeries(overview?.history ?? const [], selectedColumn);

  ProductHoldingsSummary get holdingsSummary => summarizeProductHoldings(holdings, product?.id ?? '', selectedColumnKey);

  int? get gainPerItemCents => computeGainPerItemCents(retainedValueDescription.valueCents, holdingsSummary.averagePurchaseCents);

  PriceCell? cellOfSnapshot(String snapshotId) {
    for (final priceCell in cells) {
      if (priceCell.snapshotId == snapshotId) return priceCell;
    }
    return null;
  }

  ProductState copyWith({
    ProductLoadStatus? loadStatus,
    ValueGetter<String?>? loadFailureMessage,
    CatalogueProduct? product,
    ProductPriceOverview? overview,
    List<StockItem>? holdings,
    ValueGetter<String?>? selectedColumnKey,
    ValueGetter<String?>? errorMessage,
    ValueGetter<String?>? refreshMessage,
    bool? isRefreshing,
    bool? isBusy,
  }) =>
      ProductState(
        loadStatus: loadStatus ?? this.loadStatus,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        product: product ?? this.product,
        overview: overview ?? this.overview,
        holdings: holdings ?? this.holdings,
        selectedColumnKey: selectedColumnKey == null ? this.selectedColumnKey : selectedColumnKey(),
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        refreshMessage: refreshMessage == null ? this.refreshMessage : refreshMessage(),
        isRefreshing: isRefreshing ?? this.isRefreshing,
        isBusy: isBusy ?? this.isBusy,
      );

  @override
  List<Object?> get props => [
        loadStatus, loadFailureMessage, product, overview, holdings, selectedColumnKey, errorMessage, refreshMessage, isRefreshing, isBusy,
      ];
}

class ProductCubit extends Cubit<ProductState> {
  ProductCubit(this._productsRepository, {required this.productId, this.preferredCondition}) : super(const ProductState());

  final ProductsRepository _productsRepository;
  final String productId;
  final String? preferredCondition;

  Future<void> load() async {
    unawaited(_loadHoldings());
    await _reloadScreen();
  }

  Future<void> _loadHoldings() async {
    try {
      final holdings = await _productsRepository.fetchHoldings(productId);
      if (!isClosed) emit(state.copyWith(holdings: holdings));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> _reloadScreen() async {
    try {
      final product = await _productsRepository.fetchProduct(productId);
      final overview = await _productsRepository.fetchPriceOverview(productId);
      if (isClosed) return;
      final columns = buildPriceColumns(product.category, overview.cells);
      final keepsSelection = columns.any((column) => column.key == state.selectedColumnKey);
      emit(state.copyWith(
        loadStatus: ProductLoadStatus.loaded,
        loadFailureMessage: () => null,
        product: product,
        overview: overview,
        selectedColumnKey: keepsSelection ? null : () => chooseDefaultColumnKey(columns, preferredCondition),
      ));
    } on KairosApiFailure catch (failure) {
      if (isClosed) return;
      if (failure.statusCode == _notFoundStatusCode) {
        emit(state.copyWith(loadStatus: ProductLoadStatus.notFound));
      } else if (state.loadStatus != ProductLoadStatus.loaded) {
        emit(state.copyWith(loadStatus: ProductLoadStatus.failed, loadFailureMessage: () => failure.message));
      } else {
        emit(state.copyWith(errorMessage: () => failure.message));
      }
    }
  }

  Future<void> retryLoad() async {
    emit(state.copyWith(loadStatus: ProductLoadStatus.loading, loadFailureMessage: () => null));
    await load();
  }

  void selectColumn(String columnKey) => emit(state.copyWith(selectedColumnKey: () => columnKey));

  Future<bool> _runExclusively(Future<bool> Function() action) async {
    if (state.isBusy) {
      return false;
    }
    emit(state.copyWith(isBusy: true));
    try {
      return await action();
    } finally {
      if (!isClosed) emit(state.copyWith(isBusy: false, isRefreshing: false));
    }
  }

  Future<void> refreshPrices() => _runExclusively(() async {
        emit(state.copyWith(errorMessage: () => null, refreshMessage: () => null, isRefreshing: true));
        try {
          final unavailableSources = await _productsRepository.refreshPrices(productId);
          if (isClosed) return false;
          emit(state.copyWith(refreshMessage: () => describeRefreshOutcome(unavailableSources)));
          await _reloadScreen();
          return true;
        } on KairosApiFailure catch (failure) {
          if (isClosed) return false;
          emit(failure.statusCode == _tooManyRequestsStatusCode
              ? state.copyWith(refreshMessage: () => describeRefreshRefusal((failure.details['remainingMinutes'] as num?)?.toInt()))
              : state.copyWith(errorMessage: () => failure.message));
          return false;
        }
      });

  Future<void> excludeListing(String listingUrl) =>
      _changeListingExclusion(() => _productsRepository.excludeListing(productId, listingUrl), 'Annonce exclue : un nouveau relevé est programmé.');

  Future<void> restoreListing(String listingUrl) =>
      _changeListingExclusion(() => _productsRepository.restoreListing(productId, listingUrl), 'Annonce rétablie : un nouveau relevé est programmé.');

  Future<void> _changeListingExclusion(Future<void> Function() exclusionChange, String successMessage) => _runExclusively(() async {
        emit(state.copyWith(errorMessage: () => null));
        try {
          await exclusionChange();
          if (isClosed) return false;
          emit(state.copyWith(refreshMessage: () => successMessage));
          await _reloadScreen();
          return true;
        } on KairosApiFailure catch (failure) {
          if (!isClosed) emit(state.copyWith(errorMessage: () => failure.message));
          return false;
        }
      });

  Future<bool> saveManualPrice(Map<String, Object?> manualPriceBody) => _runExclusively(() async {
        emit(state.copyWith(errorMessage: () => null));
        try {
          await _productsRepository.saveManualPrice(productId, manualPriceBody);
          await _reloadScreen();
          return true;
        } on KairosApiFailure catch (failure) {
          if (!isClosed) emit(state.copyWith(errorMessage: () => failure.message));
          return false;
        }
      });

  Future<bool> saveEbaySettings({required String? ebayQuery, required List<String> ebayExcludedKeywords}) => _runExclusively(() async {
        final product = state.product;
        if (product == null) {
          return false;
        }
        emit(state.copyWith(errorMessage: () => null));
        try {
          await _productsRepository.saveEbaySettings(product, ebayQuery: ebayQuery, ebayExcludedKeywords: ebayExcludedKeywords);
          await _reloadScreen();
          return true;
        } on KairosApiFailure catch (failure) {
          if (!isClosed) emit(state.copyWith(errorMessage: () => failure.message));
          return false;
        }
      });
}
