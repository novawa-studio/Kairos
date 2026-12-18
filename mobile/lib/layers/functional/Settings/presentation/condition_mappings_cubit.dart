import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/data/condition_mappings_repository.dart';
import 'package:kairos/layers/functional/Settings/domain/condition_rules.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class EditedTitleRule extends Equatable {
  const EditedTitleRule({required this.id, required this.category, required this.keywords, required this.kairosCondition});

  factory EditedTitleRule.fromRule(TitleConditionRule rule) =>
      EditedTitleRule(id: rule.id, category: rule.category, keywords: rule.keywords, kairosCondition: rule.kairosCondition);

  final String id;
  final ProductCategory category;
  final List<String> keywords;
  final ConditionCode kairosCondition;

  EditedTitleRule copyWith({List<String>? keywords, ConditionCode? kairosCondition}) => EditedTitleRule(
        id: id,
        category: category,
        keywords: keywords ?? this.keywords,
        kairosCondition: kairosCondition ?? this.kairosCondition,
      );

  @override
  List<Object> get props => [id, category, keywords, kairosCondition];
}

class ConditionMappingsState extends Equatable {
  const ConditionMappingsState({
    this.catalogue = const ConditionMappingsCatalogue(mappings: [], rules: []),
    this.isLoading = true,
    this.hasLoaded = false,
    this.loadFailureMessage,
    this.errorMessage,
    this.newMappingCategory = ProductCategory.pokemonSealed,
    this.newMappingCondition = ConditionCode.sealedNew,
    this.newRuleCategory = ProductCategory.pokemonSealed,
    this.newRuleKeywords = const [],
    this.newRuleCondition = ConditionCode.openedIncomplete,
    this.editedRule,
  });

  final ConditionMappingsCatalogue catalogue;
  final bool isLoading;
  final bool hasLoaded;
  final String? loadFailureMessage;
  final String? errorMessage;
  final ProductCategory newMappingCategory;
  final ConditionCode newMappingCondition;
  final ProductCategory newRuleCategory;
  final List<String> newRuleKeywords;
  final ConditionCode newRuleCondition;
  final EditedTitleRule? editedRule;

  ConditionMappingsState copyWith({
    ConditionMappingsCatalogue? catalogue,
    bool? isLoading,
    bool? hasLoaded,
    String? Function()? loadFailureMessage,
    String? Function()? errorMessage,
    ProductCategory? newMappingCategory,
    ConditionCode? newMappingCondition,
    ProductCategory? newRuleCategory,
    List<String>? newRuleKeywords,
    ConditionCode? newRuleCondition,
    EditedTitleRule? Function()? editedRule,
  }) =>
      ConditionMappingsState(
        catalogue: catalogue ?? this.catalogue,
        isLoading: isLoading ?? this.isLoading,
        hasLoaded: hasLoaded ?? this.hasLoaded,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        newMappingCategory: newMappingCategory ?? this.newMappingCategory,
        newMappingCondition: newMappingCondition ?? this.newMappingCondition,
        newRuleCategory: newRuleCategory ?? this.newRuleCategory,
        newRuleKeywords: newRuleKeywords ?? this.newRuleKeywords,
        newRuleCondition: newRuleCondition ?? this.newRuleCondition,
        editedRule: editedRule == null ? this.editedRule : editedRule(),
      );

  @override
  List<Object?> get props => [
        catalogue,
        isLoading,
        hasLoaded,
        loadFailureMessage,
        errorMessage,
        newMappingCategory,
        newMappingCondition,
        newRuleCategory,
        newRuleKeywords,
        newRuleCondition,
        editedRule,
      ];
}

class ConditionMappingsCubit extends Cubit<ConditionMappingsState> {
  ConditionMappingsCubit(this._repository) : super(const ConditionMappingsState());

  final ConditionMappingsRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, loadFailureMessage: () => null));
    try {
      final catalogue = await _repository.load();
      if (!isClosed) emit(state.copyWith(catalogue: catalogue, isLoading: false, hasLoaded: true));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoading: false, loadFailureMessage: () => failure.message));
    }
  }

  void selectNewMappingCategory(ProductCategory category) => emit(state.copyWith(
        newMappingCategory: category,
        newMappingCondition: conditionKeptInCategory(category, state.newMappingCondition),
      ));

  void selectNewMappingCondition(ConditionCode condition) => emit(state.copyWith(newMappingCondition: condition));

  Future<bool> addMapping({required String sourceText, required String sourceConditionText}) => _mutate(
        () => _repository.saveMapping(ConditionMapping(
          category: state.newMappingCategory,
          source: sourceText,
          sourceCondition: sourceConditionText.trim(),
          kairosCondition: state.newMappingCondition,
        )),
      );

  Future<void> changeMappingCondition(ConditionMapping mapping, ConditionCode condition) =>
      _mutate(() => _repository.saveMapping(mapping.withKairosCondition(condition)));

  Future<void> deleteMapping(ConditionMapping mapping) => _mutate(() => _repository.deleteMapping(mapping));

  void selectNewRuleCategory(ProductCategory category) => emit(state.copyWith(
        newRuleCategory: category,
        newRuleCondition: conditionKeptInCategory(category, state.newRuleCondition),
      ));

  void selectNewRuleCondition(ConditionCode condition) => emit(state.copyWith(newRuleCondition: condition));

  void addNewRuleKeyword(String typedKeyword) => emit(state.copyWith(newRuleKeywords: withKeyword(state.newRuleKeywords, typedKeyword)));

  void removeNewRuleKeyword(String keyword) => emit(state.copyWith(newRuleKeywords: withoutKeyword(state.newRuleKeywords, keyword)));

  Future<void> addRule({required String pendingKeywordText, required String priorityText}) async {
    final keywords = withKeyword(state.newRuleKeywords, pendingKeywordText);
    emit(state.copyWith(newRuleKeywords: keywords));
    final isCreated = await _mutate(() => _repository.createRule(TitleRuleDraft(
          category: state.newRuleCategory,
          keywords: keywords,
          kairosCondition: state.newRuleCondition,
          priority: parsePriorityInput(priorityText),
        )));
    if (isCreated && !isClosed) emit(state.copyWith(newRuleKeywords: const []));
  }

  void startEditingRule(TitleConditionRule rule) => emit(state.copyWith(editedRule: () => EditedTitleRule.fromRule(rule)));

  void cancelEditingRule() => emit(state.copyWith(editedRule: () => null));

  void addEditedRuleKeyword(String typedKeyword) => _updateEditedRule(
        (editedRule) => editedRule.copyWith(keywords: withKeyword(editedRule.keywords, typedKeyword)),
      );

  void removeEditedRuleKeyword(String keyword) => _updateEditedRule(
        (editedRule) => editedRule.copyWith(keywords: withoutKeyword(editedRule.keywords, keyword)),
      );

  void selectEditedRuleCondition(ConditionCode condition) => _updateEditedRule((editedRule) => editedRule.copyWith(kairosCondition: condition));

  Future<void> saveEditedRule({required String pendingKeywordText, required String priorityText}) async {
    final editedRule = state.editedRule;
    if (editedRule == null) return;
    final savedRule = editedRule.copyWith(keywords: withKeyword(editedRule.keywords, pendingKeywordText));
    emit(state.copyWith(editedRule: () => savedRule));
    final isSaved = await _mutate(() => _repository.updateRule(
          savedRule.id,
          TitleRuleDraft(
            category: savedRule.category,
            keywords: savedRule.keywords,
            kairosCondition: savedRule.kairosCondition,
            priority: parsePriorityInput(priorityText),
          ),
        ));
    if (isSaved && !isClosed && state.editedRule?.id == savedRule.id) emit(state.copyWith(editedRule: () => null));
  }

  Future<void> deleteRule(TitleConditionRule rule) => _mutate(() => _repository.deleteRule(rule.id));

  void _updateEditedRule(EditedTitleRule Function(EditedTitleRule editedRule) update) {
    final editedRule = state.editedRule;
    if (editedRule != null) emit(state.copyWith(editedRule: () => update(editedRule)));
  }

  Future<bool> _mutate(Future<void> Function() mutation) async {
    emit(state.copyWith(errorMessage: () => null));
    try {
      await mutation();
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(errorMessage: () => failure.message));
      return false;
    }
    await load();
    return true;
  }
}
