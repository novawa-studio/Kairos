import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item_detail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class StockItemState extends Equatable {
  const StockItemState({
    this.stockItem,
    this.isLoading = true,
    this.isMissing = false,
    this.changes,
    this.locations = const [],
    this.gradingCompanies = const [],
    this.actionFailureMessage,
    this.isSaving = false,
    this.isReceiving = false,
    this.formRevision = 0,
  });

  final StockItem? stockItem;
  final bool isLoading;
  final bool isMissing;
  final List<CatalogueChange>? changes;
  final List<LabelledRow> locations;
  final List<String> gradingCompanies;
  final String? actionFailureMessage;
  final bool isSaving;
  final bool isReceiving;
  final int formRevision;

  String get locationLabel {
    final locationId = stockItem?.locationId;
    return locations.where((location) => location.id == locationId).firstOrNull?.text ?? '—';
  }

  StockItemState copyWith({
    StockItem? stockItem,
    bool? isLoading,
    bool? isMissing,
    List<CatalogueChange>? Function()? changes,
    List<LabelledRow>? locations,
    List<String>? gradingCompanies,
    String? Function()? actionFailureMessage,
    bool? isSaving,
    bool? isReceiving,
    int? formRevision,
  }) =>
      StockItemState(
        stockItem: stockItem ?? this.stockItem,
        isLoading: isLoading ?? this.isLoading,
        isMissing: isMissing ?? this.isMissing,
        changes: changes == null ? this.changes : changes(),
        locations: locations ?? this.locations,
        gradingCompanies: gradingCompanies ?? this.gradingCompanies,
        actionFailureMessage: actionFailureMessage == null ? this.actionFailureMessage : actionFailureMessage(),
        isSaving: isSaving ?? this.isSaving,
        isReceiving: isReceiving ?? this.isReceiving,
        formRevision: formRevision ?? this.formRevision,
      );

  @override
  List<Object?> get props => [
        stockItem, isLoading, isMissing, changes, locations, gradingCompanies, actionFailureMessage, isSaving, isReceiving, formRevision,
      ];
}

class StockItemCubit extends Cubit<StockItemState> {
  StockItemCubit({required this.stockItemId, required this._stockRepository, required this._locationsRepository})
      : super(const StockItemState());

  final String stockItemId;
  final StockRepository _stockRepository;
  final LocationsRepository _locationsRepository;

  Future<void> start() => Future.wait([loadDetail(), _loadLocations(), _loadGradingCompanies()]);

  Future<void> refresh() => Future.wait([loadDetail(), _loadLocations(), _loadGradingCompanies()]);

  Future<void> loadDetail() async {
    final StockItem stockItem;
    try {
      stockItem = await _stockRepository.fetchStockItem(stockItemId);
    } on KairosApiFailure {
      if (!isClosed) emit(state.copyWith(isLoading: false, isMissing: state.stockItem == null));
      return;
    }
    List<CatalogueChange>? changes;
    try {
      changes = await _stockRepository.listProductChanges(stockItem.productId);
    } on KairosApiFailure {
      changes = null;
    }
    if (isClosed) return;
    emit(state.copyWith(
      stockItem: stockItem,
      isLoading: false,
      isMissing: false,
      changes: () => changes,
      formRevision: state.formRevision + 1,
    ));
  }

  Future<void> _loadLocations() async {
    try {
      final locations = await _locationsRepository.list();
      if (!isClosed) emit(state.copyWith(locations: locations));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> _loadGradingCompanies() async {
    try {
      final gradingCompanies = await _stockRepository.listGradingCompanies();
      if (!isClosed) emit(state.copyWith(gradingCompanies: gradingCompanies));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> markAsReceived() async {
    if (state.isReceiving) return;
    emit(state.copyWith(isReceiving: true, actionFailureMessage: () => null));
    try {
      await _stockRepository.receiveStockItem(stockItemId, todayAsCalendarDate());
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isReceiving: false, actionFailureMessage: () => failure.message));
      return;
    }
    await loadDetail();
    if (!isClosed) emit(state.copyWith(isReceiving: false));
  }

  Future<void> save(StockItemEditedValues editedValues) async {
    final stockItem = state.stockItem;
    if (stockItem == null || state.isSaving) return;
    emit(state.copyWith(isSaving: true, actionFailureMessage: () => null));
    try {
      await _stockRepository.updateStockItem(
        stockItemId,
        editedValues.toChangesBody(isGradedCard: stockItem.productCategory == ProductCategory.gradedCard),
      );
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isSaving: false, actionFailureMessage: () => failure.message));
      return;
    }
    await loadDetail();
    if (!isClosed) emit(state.copyWith(isSaving: false));
  }

  Future<String?> cancelPurchase() async {
    final stockItem = state.stockItem;
    if (stockItem == null) return null;
    try {
      await _stockRepository.cancelPurchase(stockItem.purchaseId);
      return null;
    } on KairosApiFailure catch (failure) {
      return failure.message;
    }
  }
}
