import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Sales/data/sales_repository.dart';
import 'package:kairos/layers/functional/Sales/domain/platform_fee.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_preselection.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_profit.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_stock_groups.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_submission.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class NewSaleState extends Equatable {
  const NewSaleState({
    required this.soldOn,
    this.requestedStockItemIds,
    this.isLoadingStock = true,
    this.stockFailureMessage,
    this.availableStockItems = const [],
    this.persons = const [],
    this.platformFeeRates = const [],
    this.latestPackagingCostCents,
    this.chosenStockItemIds,
    this.platform = '',
    this.totalPriceText = '',
    this.isNotYetPaid = false,
    this.buyerPersonId,
    this.isShippingIncluded = false,
    this.shippingCostText = '',
    this.typedPlatformFeesText,
    this.typedPackagingCostText,
    this.trackingReference = '',
    this.errorMessage = '',
    this.isSubmitting = false,
    this.recordedSaleId,
    this.createdTotalPriceCents,
  });

  final String soldOn;
  final String? requestedStockItemIds;
  final bool isLoadingStock;
  final String? stockFailureMessage;
  final List<StockItem> availableStockItems;
  final List<LabelledRow> persons;
  final List<PlatformFeeRate> platformFeeRates;
  final int? latestPackagingCostCents;
  final List<String>? chosenStockItemIds;
  final String platform;
  final String totalPriceText;
  final bool isNotYetPaid;
  final String? buyerPersonId;
  final bool isShippingIncluded;
  final String shippingCostText;
  final String? typedPlatformFeesText;
  final String? typedPackagingCostText;
  final String trackingReference;
  final String errorMessage;
  final bool isSubmitting;
  final String? recordedSaleId;
  final int? createdTotalPriceCents;

  bool get isLocked => recordedSaleId != null;

  List<String> get selectedStockItemIds =>
      chosenStockItemIds ?? readPreselectedStockItemIds(requestedStockItemIds, availableStockItems.map((stockItem) => stockItem.id));

  List<SaleStockGroup> get saleStockGroups => groupStockItemsForSale(availableStockItems);

  String get platformFeesText =>
      typedOrSuggestedAmountText(typedPlatformFeesText, suggestPlatformFeesCents(platformFeeRates, platform, totalPriceText));

  String get packagingCostText => typedOrSuggestedAmountText(typedPackagingCostText, suggestPackagingCostCents(latestPackagingCostCents));

  List<String> get platformChoices =>
      mergePlatformSuggestions([for (final platformFeeRate in platformFeeRates) platformFeeRate.platform], platformSuggestions);

  String get saleExtrasSummary =>
      summarizeSaleExtras(platformFeesText: platformFeesText, packagingCostText: packagingCostText, shippingCostText: shippingCostText);

  int get saleNetCents => computeSaleNetCents(
        totalPriceCents: centsOrZero(totalPriceText),
        platformFeesCents: centsOrZero(platformFeesText),
        packagingCostCents: centsOrZero(packagingCostText),
        isShippingIncluded: isShippingIncluded,
        shippingCostCents: centsOrZero(shippingCostText),
      );

  List<int> get _selectedPurchaseCostsCents {
    final selectedIds = selectedStockItemIds.toSet();
    return [for (final stockItem in availableStockItems) if (selectedIds.contains(stockItem.id)) stockItem.allocatedPurchaseCents];
  }

  int get purchaseCostCents => _selectedPurchaseCostsCents.fold(0, (sum, purchaseCost) => sum + purchaseCost);

  int get netProfitCents => computePreviewNetProfitCents(saleNetCents, _selectedPurchaseCostsCents);

  SaleSubmissionInput get submissionInput => SaleSubmissionInput(
        soldOn: soldOn,
        platform: platform,
        buyerPersonId: buyerPersonId,
        totalPriceText: totalPriceText,
        isShippingIncluded: isShippingIncluded,
        shippingCostText: shippingCostText,
        platformFeesText: platformFeesText,
        packagingCostText: packagingCostText,
        trackingReference: trackingReference,
        stockItemIds: selectedStockItemIds,
        isNotYetPaid: isNotYetPaid,
      );

  NewSaleState copyWith({
    String? soldOn,
    bool? isLoadingStock,
    String? Function()? stockFailureMessage,
    List<StockItem>? availableStockItems,
    List<LabelledRow>? persons,
    List<PlatformFeeRate>? platformFeeRates,
    int? Function()? latestPackagingCostCents,
    List<String>? chosenStockItemIds,
    String? platform,
    String? totalPriceText,
    bool? isNotYetPaid,
    String? Function()? buyerPersonId,
    bool? isShippingIncluded,
    String? shippingCostText,
    String? typedPlatformFeesText,
    String? typedPackagingCostText,
    String? trackingReference,
    String? errorMessage,
    bool? isSubmitting,
    String? recordedSaleId,
    int? createdTotalPriceCents,
  }) =>
      NewSaleState(
        soldOn: soldOn ?? this.soldOn,
        requestedStockItemIds: requestedStockItemIds,
        isLoadingStock: isLoadingStock ?? this.isLoadingStock,
        stockFailureMessage: stockFailureMessage == null ? this.stockFailureMessage : stockFailureMessage(),
        availableStockItems: availableStockItems ?? this.availableStockItems,
        persons: persons ?? this.persons,
        platformFeeRates: platformFeeRates ?? this.platformFeeRates,
        latestPackagingCostCents: latestPackagingCostCents == null ? this.latestPackagingCostCents : latestPackagingCostCents(),
        chosenStockItemIds: chosenStockItemIds ?? this.chosenStockItemIds,
        platform: platform ?? this.platform,
        totalPriceText: totalPriceText ?? this.totalPriceText,
        isNotYetPaid: isNotYetPaid ?? this.isNotYetPaid,
        buyerPersonId: buyerPersonId == null ? this.buyerPersonId : buyerPersonId(),
        isShippingIncluded: isShippingIncluded ?? this.isShippingIncluded,
        shippingCostText: shippingCostText ?? this.shippingCostText,
        typedPlatformFeesText: typedPlatformFeesText ?? this.typedPlatformFeesText,
        typedPackagingCostText: typedPackagingCostText ?? this.typedPackagingCostText,
        trackingReference: trackingReference ?? this.trackingReference,
        errorMessage: errorMessage ?? this.errorMessage,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        recordedSaleId: recordedSaleId ?? this.recordedSaleId,
        createdTotalPriceCents: createdTotalPriceCents ?? this.createdTotalPriceCents,
      );

  @override
  List<Object?> get props => [
        soldOn, requestedStockItemIds, isLoadingStock, stockFailureMessage, availableStockItems, persons, platformFeeRates,
        latestPackagingCostCents, chosenStockItemIds, platform, totalPriceText, isNotYetPaid, buyerPersonId, isShippingIncluded,
        shippingCostText, typedPlatformFeesText, typedPackagingCostText, trackingReference, errorMessage, isSubmitting, recordedSaleId,
        createdTotalPriceCents,
      ];
}

class NewSaleCubit extends Cubit<NewSaleState> {
  NewSaleCubit({
    required this._salesRepository,
    required this._stockRepository,
    required this._personsRepository,
    required String soldOn,
    String? requestedStockItemIds,
  }) : super(NewSaleState(soldOn: soldOn, requestedStockItemIds: requestedStockItemIds));

  final SalesRepository _salesRepository;
  final StockRepository _stockRepository;
  final PersonsRepository _personsRepository;

  Future<void> start() => Future.wait([_loadStock(), _loadPersons(), _loadPlatformFeeRates(), _loadLatestPackagingCost()]);

  Future<void> _loadStock() async {
    emit(state.copyWith(isLoadingStock: true, stockFailureMessage: () => null));
    try {
      final stockItems = await _stockRepository.listStockItems(const StockListFilters(status: StockItemStatus.inStock));
      if (!isClosed) emit(state.copyWith(isLoadingStock: false, availableStockItems: stockItems));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoadingStock: false, stockFailureMessage: () => failure.message));
    }
  }

  Future<void> _loadPersons() async {
    try {
      final persons = await _personsRepository.list();
      if (!isClosed) emit(state.copyWith(persons: persons));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> _loadPlatformFeeRates() async {
    try {
      final platformFeeRates = await _salesRepository.listPlatformFeeRates();
      if (!isClosed) emit(state.copyWith(platformFeeRates: platformFeeRates));
    } on KairosApiFailure {
      return;
    }
  }

  Future<void> _loadLatestPackagingCost() async {
    try {
      final latestPackagingCostCents = await _salesRepository.fetchLatestPackagingCostCents();
      if (!isClosed) emit(state.copyWith(latestPackagingCostCents: () => latestPackagingCostCents));
    } on KairosApiFailure {
      return;
    }
  }

  void _changeSelection(String groupKey, List<String> Function(List<String> selectedStockItemIds, SaleStockGroup group) selectionChange) {
    if (state.isLocked) return;
    final group = state.saleStockGroups.where((saleStockGroup) => saleStockGroup.groupKey == groupKey).firstOrNull;
    if (group != null) {
      emit(state.copyWith(chosenStockItemIds: selectionChange(state.selectedStockItemIds, group)));
    }
  }

  void addUnitOfGroup(String groupKey) => _changeSelection(groupKey, addOldestUnitOfGroup);

  void removeUnitOfGroup(String groupKey) => _changeSelection(groupKey, removeLatestUnitOfGroup);

  void removeGroup(String groupKey) => _changeSelection(groupKey, removeAllUnitsOfGroup);

  void changeSoldOn(String soldOn) => emit(state.copyWith(soldOn: soldOn));

  void changePlatform(String platform) => emit(state.copyWith(platform: platform));

  void changeTotalPrice(String totalPriceText) => emit(state.copyWith(totalPriceText: totalPriceText));

  void changeNotYetPaid(bool isNotYetPaid) => emit(state.copyWith(isNotYetPaid: isNotYetPaid));

  void changeBuyer(String? buyerPersonId) => emit(state.copyWith(buyerPersonId: () => buyerPersonId));

  void changeShippingIncluded(bool isShippingIncluded) => emit(state.copyWith(isShippingIncluded: isShippingIncluded));

  void changeShippingCost(String shippingCostText) => emit(state.copyWith(shippingCostText: shippingCostText));

  void changePlatformFees(String platformFeesText) => emit(state.copyWith(typedPlatformFeesText: platformFeesText));

  void changePackagingCost(String packagingCostText) => emit(state.copyWith(typedPackagingCostText: packagingCostText));

  void changeTrackingReference(String trackingReference) => emit(state.copyWith(trackingReference: trackingReference));

  Future<bool> submit() async {
    if (state.isSubmitting) return false;
    final submissionInput = state.submissionInput;
    final validationMessage = validateSaleInput(submissionInput);
    emit(state.copyWith(errorMessage: validationMessage));
    if (validationMessage.isNotEmpty) return false;
    emit(state.copyWith(isSubmitting: true));
    try {
      if (state.recordedSaleId == null) {
        final saleId = await _salesRepository.createSale(submissionInput.toSaleBody());
        if (isClosed) return false;
        emit(state.copyWith(recordedSaleId: saleId, createdTotalPriceCents: centsOrZero(submissionInput.totalPriceText)));
      }
      if (submissionInput.isNotYetPaid) {
        await _salesRepository.createDebt(
          submissionInput.toDebtBody(saleId: state.recordedSaleId!, createdTotalPriceCents: state.createdTotalPriceCents),
        );
      }
      if (!isClosed) emit(state.copyWith(isSubmitting: false));
      return true;
    } on KairosApiFailure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(
          isSubmitting: false,
          errorMessage: state.recordedSaleId == null ? failure.message : describeDebtCreationFailure(failure.message),
        ));
      }
      return false;
    }
  }
}
