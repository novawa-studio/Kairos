import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/data/purchases_repository.dart';
import 'package:kairos/layers/functional/Purchases/domain/purchase_draft.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

const Duration allocationPreviewDebounce = Duration(milliseconds: 400);

class PurchaseFormState extends Equatable {
  const PurchaseFormState({
    required this.draft,
    this.locations = const [],
    this.persons = const [],
    this.gradingCompanySuggestions = const [],
    this.unitCostPreviews = const {},
    this.errorMessage,
    this.isSubmitting = false,
    this.isPurchaseConfirmed = false,
    this.recordedPurchaseId,
    this.formGeneration = 0,
    this.recordedProductIds = const [],
    this.recordedPurchaseCount = 0,
  });

  final PurchaseDraft draft;
  final List<LabelledRow> locations;
  final List<LabelledRow> persons;
  final List<String> gradingCompanySuggestions;
  final Map<int, int> unitCostPreviews;
  final String? errorMessage;
  final bool isSubmitting;
  final bool isPurchaseConfirmed;
  final String? recordedPurchaseId;
  final int formGeneration;
  final List<String> recordedProductIds;
  final int recordedPurchaseCount;

  bool get isLocked => recordedPurchaseId != null;

  String? unitCostPreviewOf(PurchaseFormLine line) {
    final unitCostCents = unitCostPreviews[line.lineKey];
    return unitCostCents == null ? null : '≈ ${formatEuros(unitCostCents)} l’unité';
  }

  String get linesTotalText {
    final linesTotalCents = draft.linesTotalCents;
    return linesTotalCents == null ? '' : formatEuros(linesTotalCents);
  }

  PurchaseFormState copyWith({
    PurchaseDraft? draft,
    List<LabelledRow>? locations,
    List<LabelledRow>? persons,
    List<String>? gradingCompanySuggestions,
    Map<int, int>? unitCostPreviews,
    ValueGetter<String?>? errorMessage,
    bool? isSubmitting,
    bool? isPurchaseConfirmed,
    ValueGetter<String?>? recordedPurchaseId,
    int? formGeneration,
    List<String>? recordedProductIds,
    int? recordedPurchaseCount,
  }) =>
      PurchaseFormState(
        draft: draft ?? this.draft,
        locations: locations ?? this.locations,
        persons: persons ?? this.persons,
        gradingCompanySuggestions: gradingCompanySuggestions ?? this.gradingCompanySuggestions,
        unitCostPreviews: unitCostPreviews ?? this.unitCostPreviews,
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        isSubmitting: isSubmitting ?? this.isSubmitting,
        isPurchaseConfirmed: isPurchaseConfirmed ?? this.isPurchaseConfirmed,
        recordedPurchaseId: recordedPurchaseId == null ? this.recordedPurchaseId : recordedPurchaseId(),
        formGeneration: formGeneration ?? this.formGeneration,
        recordedProductIds: recordedProductIds ?? this.recordedProductIds,
        recordedPurchaseCount: recordedPurchaseCount ?? this.recordedPurchaseCount,
      );

  @override
  List<Object?> get props => [
        draft, locations, persons, gradingCompanySuggestions, unitCostPreviews, errorMessage, isSubmitting, isPurchaseConfirmed,
        recordedPurchaseId, formGeneration, recordedProductIds, recordedPurchaseCount,
      ];
}

class PurchaseFormCubit extends Cubit<PurchaseFormState> {
  PurchaseFormCubit({
    required this._purchasesRepository,
    required this._locationsRepository,
    required this._personsRepository,
    String? today,
  }) : super(PurchaseFormState(draft: PurchaseDraft(purchasedOn: today ?? todayAsCalendarDate())));

  final PurchasesRepository _purchasesRepository;
  final LocationsRepository _locationsRepository;
  final PersonsRepository _personsRepository;
  int _lastLineKey = 0;
  int _latestPreviewNumber = 0;
  String? _latestPreviewSignature;
  Timer? _pendingPreview;

  Future<void> load() async {
    await Future.wait([_loadLocations(), _loadPersons(), _loadGradingCompanies()]);
  }

  Future<void> _loadLocations() async {
    try {
      final locations = await _locationsRepository.list();
      if (!isClosed) emit(state.copyWith(locations: locations));
    } on KairosApiFailure {
      return;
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

  Future<void> _loadGradingCompanies() async {
    try {
      final gradingCompanies = await _purchasesRepository.listGradingCompanies();
      if (!isClosed) emit(state.copyWith(gradingCompanySuggestions: gradingCompanies));
    } on KairosApiFailure {
      return;
    }
  }

  void _changeDraft(PurchaseDraft Function(PurchaseDraft draft) change) {
    if (state.isLocked) {
      return;
    }
    emit(state.copyWith(draft: change(state.draft)));
    _scheduleAllocationPreview();
  }

  void addLine(ProductReference product) => _changeDraft((draft) => draft.withProductAdded(product, newLineKey: ++_lastLineKey));

  void removeLine(int lineKey) => _changeDraft((draft) => draft.withoutLine(lineKey));

  void incrementQuantity(int lineKey) => _changeDraft((draft) => draft.withOneUnitMore(lineKey));

  void decrementQuantity(int lineKey) => _changeDraft((draft) => draft.withOneUnitLess(lineKey));

  void removeLatestLineOfProduct(String productId) => _changeDraft((draft) => draft.withLatestUnitOfProductRemoved(productId));

  void changeLine(int lineKey, PurchaseFormLine Function(PurchaseFormLine line) change) =>
      _changeDraft((draft) => draft.withLineChanged(lineKey, change));

  void changePurchasedOn(String purchasedOn) => _changeDraft((draft) => draft.copyWith(purchasedOn: purchasedOn));

  void changePurchaseLocation(String? locationId) => _changeDraft((draft) => draft.copyWith(purchaseLocationId: () => locationId));

  void changeSellerLabel(String sellerLabel) => _changeDraft((draft) => draft.copyWith(sellerLabel: sellerLabel));

  void changeTotalPriceText(String totalPriceText) => _changeDraft((draft) => draft.copyWith(totalPriceText: totalPriceText));

  void changeFeesText(String feesText) => _changeDraft((draft) => draft.copyWith(feesText: feesText));

  void changePricedPerLine(bool isPricedPerLine) => _changeDraft((draft) => draft.copyWith(isPricedPerLine: isPricedPerLine));

  void changeInTransit(bool isInTransit) => _changeDraft((draft) => draft.copyWith(isInTransit: isInTransit));

  void changeTrackingReference(String trackingReference) => _changeDraft((draft) => draft.copyWith(trackingReference: trackingReference));

  void changeAdvancedByPerson(String? personId) => _changeDraft((draft) => draft.copyWith(advancedByPersonId: () => personId));

  void changeAdvancedAmountText(String advancedAmountText) =>
      _changeDraft((draft) => draft.copyWith(advancedAmountText: advancedAmountText));

  void dismissConfirmation() => emit(state.copyWith(isPurchaseConfirmed: false));

  void _scheduleAllocationPreview() {
    final previewRequest = state.draft.allocationPreviewRequest;
    final previewSignature = previewRequest?.signature;
    if (previewSignature == _latestPreviewSignature) {
      return;
    }
    _latestPreviewSignature = previewSignature;
    _pendingPreview?.cancel();
    final previewNumber = ++_latestPreviewNumber;
    if (previewRequest == null) {
      if (state.unitCostPreviews.isNotEmpty) emit(state.copyWith(unitCostPreviews: const {}));
      return;
    }
    _pendingPreview = Timer(allocationPreviewDebounce, () => _fetchAllocationPreview(previewRequest, previewNumber));
  }

  Future<void> _fetchAllocationPreview(AllocationPreviewRequest previewRequest, int previewNumber) async {
    try {
      final allocatedPurchaseCents = await _purchasesRepository.previewAllocation(previewRequest.body);
      if (previewNumber == _latestPreviewNumber && !isClosed) {
        emit(state.copyWith(unitCostPreviews: firstUnitCostByLineKey(previewRequest.unitLineKeys, allocatedPurchaseCents)));
      }
    } on KairosApiFailure {
      if (previewNumber == _latestPreviewNumber && !isClosed) {
        emit(state.copyWith(unitCostPreviews: const {}));
      }
    }
  }

  Future<List<String>?> submit() async {
    if (state.isSubmitting) {
      return null;
    }
    emit(state.copyWith(isPurchaseConfirmed: false, errorMessage: () => null));
    final validationMessage = state.draft.validate();
    if (validationMessage != null) {
      emit(state.copyWith(errorMessage: () => validationMessage));
      return null;
    }
    final draft = state.draft;
    final purchasedProductIds = [for (final line in draft.lines) line.product.id];
    emit(state.copyWith(isSubmitting: true));
    try {
      var purchaseId = state.recordedPurchaseId;
      if (purchaseId == null) {
        purchaseId = await _purchasesRepository.createPurchase(draft.toPurchaseBody());
        if (isClosed) return null;
        emit(state.copyWith(recordedPurchaseId: () => purchaseId));
      }
      final advanceDebtBody = draft.toAdvanceDebtBody(purchaseId);
      if (advanceDebtBody != null) {
        await _purchasesRepository.createDebt(advanceDebtBody);
      }
      if (isClosed) return null;
      _pendingPreview?.cancel();
      _latestPreviewNumber++;
      _latestPreviewSignature = null;
      emit(state.copyWith(
        draft: draft.afterRecording(),
        unitCostPreviews: const {},
        isSubmitting: false,
        isPurchaseConfirmed: true,
        recordedPurchaseId: () => null,
        formGeneration: state.formGeneration + 1,
        recordedProductIds: purchasedProductIds,
        recordedPurchaseCount: state.recordedPurchaseCount + 1,
      ));
      unawaited(_loadGradingCompanies());
      return purchasedProductIds;
    } on KairosApiFailure catch (failure) {
      if (!isClosed) {
        final failureMessage = state.recordedPurchaseId == null
            ? failure.message
            : 'L’achat est enregistré, mais la dette n’a pas pu être créée : ${failure.message} Réessayez pour la créer.';
        emit(state.copyWith(isSubmitting: false, errorMessage: () => failureMessage));
      }
      return null;
    }
  }

  @override
  Future<void> close() {
    _pendingPreview?.cancel();
    return super.close();
  }
}
