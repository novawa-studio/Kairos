import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Stock/data/stock_list_mode_store.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class StockListState extends Equatable {
  const StockListState({
    this.stockItems = const [],
    this.isLoadingItems = true,
    this.itemsFailureMessage,
    this.locations = const [],
    this.valuationsByStockItemId = const {},
    this.filters = const StockListFilters(),
    this.sortKey = StockSortKey.recent,
    this.listMode = StockListMode.byProduct,
    this.isSelecting = false,
    this.selectedStockItemIds = const [],
    this.expandedProductIds = const {},
    this.isRefreshingPrices = false,
    this.priceRefreshInformation,
    this.priceRefreshFailure,
  });

  final List<StockItem> stockItems;
  final bool isLoadingItems;
  final String? itemsFailureMessage;
  final List<LabelledRow> locations;
  final Map<String, StockItemValuation> valuationsByStockItemId;
  final StockListFilters filters;
  final StockSortKey sortKey;
  final StockListMode listMode;
  final bool isSelecting;
  final List<String> selectedStockItemIds;
  final Set<String> expandedProductIds;
  final bool isRefreshingPrices;
  final String? priceRefreshInformation;
  final String? priceRefreshFailure;

  List<StockItemListRow> get sortedRows => sortStockItemListRows(
        buildStockItemListRows(stockItems, valuationsByStockItemId, {for (final location in locations) location.id: location.text}),
        sortKey,
      );

  StockListState copyWith({
    List<StockItem>? stockItems,
    bool? isLoadingItems,
    String? Function()? itemsFailureMessage,
    List<LabelledRow>? locations,
    Map<String, StockItemValuation>? valuationsByStockItemId,
    StockListFilters? filters,
    StockSortKey? sortKey,
    StockListMode? listMode,
    bool? isSelecting,
    List<String>? selectedStockItemIds,
    Set<String>? expandedProductIds,
    bool? isRefreshingPrices,
    String? Function()? priceRefreshInformation,
    String? Function()? priceRefreshFailure,
  }) =>
      StockListState(
        stockItems: stockItems ?? this.stockItems,
        isLoadingItems: isLoadingItems ?? this.isLoadingItems,
        itemsFailureMessage: itemsFailureMessage == null ? this.itemsFailureMessage : itemsFailureMessage(),
        locations: locations ?? this.locations,
        valuationsByStockItemId: valuationsByStockItemId ?? this.valuationsByStockItemId,
        filters: filters ?? this.filters,
        sortKey: sortKey ?? this.sortKey,
        listMode: listMode ?? this.listMode,
        isSelecting: isSelecting ?? this.isSelecting,
        selectedStockItemIds: selectedStockItemIds ?? this.selectedStockItemIds,
        expandedProductIds: expandedProductIds ?? this.expandedProductIds,
        isRefreshingPrices: isRefreshingPrices ?? this.isRefreshingPrices,
        priceRefreshInformation: priceRefreshInformation == null ? this.priceRefreshInformation : priceRefreshInformation(),
        priceRefreshFailure: priceRefreshFailure == null ? this.priceRefreshFailure : priceRefreshFailure(),
      );

  @override
  List<Object?> get props => [
        stockItems, isLoadingItems, itemsFailureMessage, locations, valuationsByStockItemId, filters, sortKey, listMode, isSelecting,
        selectedStockItemIds, expandedProductIds, isRefreshingPrices, priceRefreshInformation, priceRefreshFailure,
      ];
}

class StockListCubit extends Cubit<StockListState> {
  StockListCubit({
    required this._stockRepository,
    required this._locationsRepository,
    required this._listModeStore,
    StockListFilters initialFilters = const StockListFilters(),
    this.searchDebounce = const Duration(milliseconds: 300),
  }) : super(StockListState(filters: initialFilters));

  final StockRepository _stockRepository;
  final LocationsRepository _locationsRepository;
  final StockListModeStore _listModeStore;
  final Duration searchDebounce;
  Timer? _searchTimer;
  int _latestItemsRequest = 0;

  Future<void> start() async {
    await Future.wait([_readListMode(), _loadLocations(), _loadValuations(), loadStockItems()]);
  }

  Future<void> refresh() async {
    await Future.wait([_loadLocations(), _loadValuations(), loadStockItems()]);
  }

  Future<void> _readListMode() async {
    final listMode = await _listModeStore.read();
    if (!isClosed) emit(state.copyWith(listMode: listMode));
  }

  Future<void> _loadLocations() async {
    try {
      final locations = await _locationsRepository.list();
      if (!isClosed) emit(state.copyWith(locations: locations));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> _loadValuations() async {
    try {
      final stockValue = await _stockRepository.fetchStockValue();
      if (!isClosed) emit(state.copyWith(valuationsByStockItemId: stockValue.valuationsByStockItemId));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> loadStockItems() async {
    final itemsRequest = ++_latestItemsRequest;
    emit(state.copyWith(isLoadingItems: true, itemsFailureMessage: () => null));
    try {
      final stockItems = await _stockRepository.listStockItems(state.filters);
      if (isClosed || itemsRequest != _latestItemsRequest) return;
      final displayedIds = stockItems.map((stockItem) => stockItem.id);
      emit(state.copyWith(
        stockItems: stockItems,
        isLoadingItems: false,
        selectedStockItemIds: keepDisplayedSelection(state.selectedStockItemIds, displayedIds),
      ));
    } on KairosApiFailure catch (failure) {
      if (isClosed || itemsRequest != _latestItemsRequest) return;
      emit(state.copyWith(isLoadingItems: false, itemsFailureMessage: () => failure.message));
    }
  }

  void changeSearch(String search) {
    emit(state.copyWith(filters: state.filters.copyWith(search: search)));
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDebounce, loadStockItems);
  }

  Future<void> changeCategory(ProductCategory? category) => _changeFilters(state.filters.copyWith(category: () => category));

  Future<void> changeStatus(StockItemStatus? status) => _changeFilters(state.filters.copyWith(status: () => status));

  Future<void> changeLocation(String? locationId) => _changeFilters(state.filters.copyWith(locationId: () => locationId));

  Future<void> _changeFilters(StockListFilters filters) async {
    if (filters == state.filters) return;
    emit(state.copyWith(filters: filters));
    await loadStockItems();
  }

  void changeSortKey(StockSortKey sortKey) => emit(state.copyWith(sortKey: sortKey));

  Future<void> changeListMode(StockListMode listMode) async {
    emit(state.copyWith(listMode: listMode));
    await _listModeStore.write(listMode);
  }

  void toggleProductExpansion(String productId) {
    final expandedProductIds = {...state.expandedProductIds};
    if (!expandedProductIds.remove(productId)) {
      expandedProductIds.add(productId);
    }
    emit(state.copyWith(expandedProductIds: expandedProductIds));
  }

  void startSelecting() => emit(state.copyWith(isSelecting: true, selectedStockItemIds: const []));

  void stopSelecting() => emit(state.copyWith(isSelecting: false, selectedStockItemIds: const []));

  void toggleStockItem(String stockItemId) => emit(state.copyWith(
        isSelecting: true,
        selectedStockItemIds: toggleStockItemSelection(state.isSelecting ? state.selectedStockItemIds : const [], stockItemId),
      ));

  void toggleProductGroup(List<String> groupUnitIds) => emit(state.copyWith(
        isSelecting: true,
        selectedStockItemIds: toggleGroupSelection(state.isSelecting ? state.selectedStockItemIds : const [], groupUnitIds),
      ));

  Future<void> refreshPrices() async {
    if (state.isRefreshingPrices) return;
    emit(state.copyWith(isRefreshingPrices: true, priceRefreshInformation: () => null, priceRefreshFailure: () => null));
    try {
      final queuedProductCount = await _stockRepository.refreshPrices();
      if (!isClosed) {
        emit(state.copyWith(isRefreshingPrices: false, priceRefreshInformation: () => describeQueuedPriceRefresh(queuedProductCount)));
      }
    } on KairosApiFailure {
      if (!isClosed) {
        emit(state.copyWith(isRefreshingPrices: false, priceRefreshFailure: () => 'Impossible de programmer le relevé des prix.'));
      }
    }
  }

  Future<String?> relocateSelection(String? locationId) async {
    try {
      await _stockRepository.relocateStockItems(state.selectedStockItemIds, locationId);
    } on KairosApiFailure catch (failure) {
      return failure.message;
    }
    if (isClosed) return null;
    stopSelecting();
    unawaited(loadStockItems());
    return null;
  }

  @override
  Future<void> close() {
    _searchTimer?.cancel();
    return super.close();
  }
}
