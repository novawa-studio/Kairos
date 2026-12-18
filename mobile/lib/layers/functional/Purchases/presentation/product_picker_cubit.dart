import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/data/catalogue_repository.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_search.dart';
import 'package:kairos/layers/functional/Purchases/domain/product_picking.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

const Duration catalogueSearchDebounce = Duration(milliseconds: 400);

class ProductPickerState extends Equatable {
  const ProductPickerState({
    this.choices = const ProductPickingChoices(),
    this.searchText = '',
    this.sealedProductKind,
    this.candidates = const [],
    this.unavailableSources = const [],
    this.isSearching = false,
    this.hasSearchFailed = false,
    this.hasSearchOutcome = false,
    this.cardSetChoices = const [],
    this.isLoadingCardSets = false,
    this.haveCardSetsFailed = false,
    this.cardSetFilterText = '',
    this.isCreating = false,
    this.hasCreationFailed = false,
  });

  final ProductPickingChoices choices;
  final String searchText;
  final String? sealedProductKind;
  final List<ProductCandidate> candidates;
  final List<String> unavailableSources;
  final bool isSearching;
  final bool hasSearchFailed;
  final bool hasSearchOutcome;
  final List<CardSetChoice> cardSetChoices;
  final bool isLoadingCardSets;
  final bool haveCardSetsFailed;
  final String cardSetFilterText;
  final bool isCreating;
  final bool hasCreationFailed;

  ProductPickingStep get step => resolveProductPickingStep(choices);

  String get searchFieldLabel => describeSearchFieldLabel(choices);

  List<String> get sealedProductKindOptions => listSealedProductKindOptions(choices.productCategory, candidates);

  List<CandidateGroup> get candidateGroups => groupCandidatesByOrigin(candidates, sealedProductKind);

  bool get hasNoResult => hasSearchOutcome && !isSearching && candidateGroups.isEmpty;

  List<String> get unavailableMessages => [for (final sourceName in unavailableSources) describeUnavailableSearchSource(sourceName)];

  List<CardSetChoice> get filteredCardSetChoices =>
      [for (final cardSetChoice in cardSetChoices) if (matchesCardSetName(cardSetChoice.name, cardSetFilterText)) cardSetChoice];

  String get chosenCardSetLabel {
    for (final cardSetChoice in cardSetChoices) {
      if (cardSetChoice.id == choices.cardSetId) return cardSetChoice.name;
    }
    return 'Sans extension';
  }

  ProductPickerState copyWith({
    ProductPickingChoices? choices,
    String? searchText,
    ValueGetter<String?>? sealedProductKind,
    List<ProductCandidate>? candidates,
    List<String>? unavailableSources,
    bool? isSearching,
    bool? hasSearchFailed,
    bool? hasSearchOutcome,
    List<CardSetChoice>? cardSetChoices,
    bool? isLoadingCardSets,
    bool? haveCardSetsFailed,
    String? cardSetFilterText,
    bool? isCreating,
    bool? hasCreationFailed,
  }) =>
      ProductPickerState(
        choices: choices ?? this.choices,
        searchText: searchText ?? this.searchText,
        sealedProductKind: sealedProductKind == null ? this.sealedProductKind : sealedProductKind(),
        candidates: candidates ?? this.candidates,
        unavailableSources: unavailableSources ?? this.unavailableSources,
        isSearching: isSearching ?? this.isSearching,
        hasSearchFailed: hasSearchFailed ?? this.hasSearchFailed,
        hasSearchOutcome: hasSearchOutcome ?? this.hasSearchOutcome,
        cardSetChoices: cardSetChoices ?? this.cardSetChoices,
        isLoadingCardSets: isLoadingCardSets ?? this.isLoadingCardSets,
        haveCardSetsFailed: haveCardSetsFailed ?? this.haveCardSetsFailed,
        cardSetFilterText: cardSetFilterText ?? this.cardSetFilterText,
        isCreating: isCreating ?? this.isCreating,
        hasCreationFailed: hasCreationFailed ?? this.hasCreationFailed,
      );

  @override
  List<Object?> get props => [
        choices, searchText, sealedProductKind, candidates, unavailableSources, isSearching, hasSearchFailed, hasSearchOutcome,
        cardSetChoices, isLoadingCardSets, haveCardSetsFailed, cardSetFilterText, isCreating, hasCreationFailed,
      ];
}

class ProductPickerCubit extends Cubit<ProductPickerState> {
  ProductPickerCubit(this._catalogueRepository) : super(const ProductPickerState());

  final CatalogueRepository _catalogueRepository;
  int _latestSearchNumber = 0;
  Timer? _pendingSearch;

  void chooseCategory(ProductCategory productCategory) {
    _changeChoices(ProductPickingChoices(productCategory: productCategory), cardSetChoices: const [], cardSetFilterText: '');
    unawaited(_loadCardSets(productCategory));
  }

  void reopenCategoryStep() => _changeChoices(const ProductPickingChoices(), cardSetChoices: const [], cardSetFilterText: '');

  void chooseCardSet(String cardSetId) =>
      _changeChoices(ProductPickingChoices(productCategory: state.choices.productCategory, cardSetId: cardSetId));

  void skipCardSet() => _changeChoices(ProductPickingChoices(productCategory: state.choices.productCategory, isCardSetSkipped: true));

  void reopenCardSetStep() => _changeChoices(ProductPickingChoices(productCategory: state.choices.productCategory));

  void changeCardSetFilter(String cardSetFilterText) => emit(state.copyWith(cardSetFilterText: cardSetFilterText));

  void changeSearchText(String searchText) {
    if (searchText == state.searchText) {
      return;
    }
    emit(state.copyWith(searchText: searchText));
    _pendingSearch?.cancel();
    _pendingSearch = Timer(catalogueSearchDebounce, _runSearch);
  }

  void chooseSealedProductKind(String? sealedProductKind) => emit(state.copyWith(sealedProductKind: () => sealedProductKind));

  void _changeChoices(ProductPickingChoices choices, {List<CardSetChoice>? cardSetChoices, String? cardSetFilterText}) {
    emit(state.copyWith(
      choices: choices,
      searchText: '',
      sealedProductKind: () => null,
      candidates: const [],
      unavailableSources: const [],
      hasSearchOutcome: false,
      cardSetChoices: cardSetChoices,
      cardSetFilterText: cardSetFilterText,
      haveCardSetsFailed: cardSetChoices == null ? null : false,
      isLoadingCardSets: cardSetChoices == null ? null : false,
    ));
    _pendingSearch?.cancel();
    unawaited(_runSearch());
  }

  Future<void> _loadCardSets(ProductCategory productCategory) async {
    if (!categoryUsesCardSets(productCategory)) {
      return;
    }
    emit(state.copyWith(isLoadingCardSets: true, haveCardSetsFailed: false));
    try {
      final cardSetChoices = await _catalogueRepository.listCardSets(productCategory);
      if (!isClosed && state.choices.productCategory == productCategory) {
        emit(state.copyWith(cardSetChoices: cardSetChoices, isLoadingCardSets: false));
      }
    } on KairosApiFailure {
      if (!isClosed && state.choices.productCategory == productCategory) {
        emit(state.copyWith(haveCardSetsFailed: true, isLoadingCardSets: false));
      }
    }
  }

  Future<void> _runSearch() async {
    final searchNumber = ++_latestSearchNumber;
    final searchQuery = buildCatalogueSearchQuery(state.choices, state.searchText);
    if (searchQuery == null) {
      emit(state.copyWith(candidates: const [], unavailableSources: const [], hasSearchOutcome: false, isSearching: false, hasSearchFailed: false));
      return;
    }
    emit(state.copyWith(isSearching: true, hasSearchFailed: false));
    try {
      final searchOutcome = await _catalogueRepository.search(searchQuery);
      if (searchNumber == _latestSearchNumber && !isClosed) {
        emit(state.copyWith(
          candidates: searchOutcome.candidates,
          unavailableSources: searchOutcome.unavailableSources,
          hasSearchOutcome: true,
          isSearching: false,
        ));
      }
    } on KairosApiFailure {
      if (searchNumber == _latestSearchNumber && !isClosed) {
        emit(state.copyWith(hasSearchFailed: true, isSearching: false));
      }
    }
  }

  Future<ProductReference?> pickCandidate(ProductCandidate candidate) async {
    final catalogueReference = candidate.catalogueReference;
    if (catalogueReference != null) {
      return catalogueReference;
    }
    return _createProduct(candidate.draft.toJson());
  }

  Future<ProductReference?> createBlankProduct(String typedName) async {
    final productCategory = state.choices.productCategory;
    if (typedName.trim().isEmpty || productCategory == null) {
      return null;
    }
    return _createProduct({
      'name': typedName,
      'category': productCategory.code,
      'seriesName': state.choices.cardSetId == null ? null : state.chosenCardSetLabel,
    });
  }

  Future<ProductReference?> _createProduct(Map<String, Object?> productDraft) async {
    if (state.isCreating) {
      return null;
    }
    emit(state.copyWith(isCreating: true, hasCreationFailed: false));
    try {
      final createdProduct = await _catalogueRepository.createProduct(productDraft);
      if (!isClosed) emit(state.copyWith(isCreating: false));
      return createdProduct;
    } on KairosApiFailure {
      if (!isClosed) emit(state.copyWith(isCreating: false, hasCreationFailed: true));
      return null;
    }
  }

  @override
  Future<void> close() {
    _pendingSearch?.cancel();
    return super.close();
  }
}
