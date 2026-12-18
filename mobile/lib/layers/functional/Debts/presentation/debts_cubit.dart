import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Debts/data/debts_repository.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/functional/Debts/domain/debt_draft.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class DebtsState extends Equatable {
  const DebtsState({
    required this.createdOn,
    this.balances = const [],
    this.openDebts = const [],
    this.settledDebts = const [],
    this.persons = const [],
    this.isLoading = true,
    this.hasLoaded = false,
    this.loadFailureMessage,
    this.pageErrorMessage,
    this.formErrorMessage,
    this.selectedPersonId,
    this.direction = DebtDirection.owedToMe,
    this.isSubmitting = false,
    this.settlingDebtId,
  });

  final List<DebtBalance> balances;
  final List<Debt> openDebts;
  final List<Debt> settledDebts;
  final List<LabelledRow> persons;
  final bool isLoading;
  final bool hasLoaded;
  final String? loadFailureMessage;
  final String? pageErrorMessage;
  final String? formErrorMessage;
  final String? selectedPersonId;
  final DebtDirection direction;
  final String createdOn;
  final bool isSubmitting;
  final String? settlingDebtId;

  DebtsState copyWith({
    List<DebtBalance>? balances,
    List<Debt>? openDebts,
    List<Debt>? settledDebts,
    List<LabelledRow>? persons,
    bool? isLoading,
    bool? hasLoaded,
    String? Function()? loadFailureMessage,
    String? Function()? pageErrorMessage,
    String? Function()? formErrorMessage,
    String? Function()? selectedPersonId,
    DebtDirection? direction,
    String? createdOn,
    bool? isSubmitting,
    String? Function()? settlingDebtId,
  }) =>
      DebtsState(
        balances: balances ?? this.balances,
        openDebts: openDebts ?? this.openDebts,
        settledDebts: settledDebts ?? this.settledDebts,
        persons: persons ?? this.persons,
        isLoading: isLoading ?? this.isLoading,
        hasLoaded: hasLoaded ?? this.hasLoaded,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        pageErrorMessage: pageErrorMessage == null ? this.pageErrorMessage : pageErrorMessage(),
        formErrorMessage: formErrorMessage == null ? this.formErrorMessage : formErrorMessage(),
        selectedPersonId: selectedPersonId == null ? this.selectedPersonId : selectedPersonId(),
        direction: direction ?? this.direction,
        createdOn: createdOn ?? this.createdOn,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        settlingDebtId: settlingDebtId == null ? this.settlingDebtId : settlingDebtId(),
      );

  @override
  List<Object?> get props => [
        balances,
        openDebts,
        settledDebts,
        persons,
        isLoading,
        hasLoaded,
        loadFailureMessage,
        pageErrorMessage,
        formErrorMessage,
        selectedPersonId,
        direction,
        createdOn,
        isSubmitting,
        settlingDebtId,
      ];
}

class DebtsCubit extends Cubit<DebtsState> {
  DebtsCubit({required this._debtsRepository, required this._personsRepository, String Function()? readToday})
      : _readToday = readToday ?? todayAsCalendarDate,
        super(DebtsState(createdOn: (readToday ?? todayAsCalendarDate)()));

  static const String creationFailureMessage = 'La dette n’a pas pu être créée.';

  final DebtsRepository _debtsRepository;
  final PersonsRepository _personsRepository;
  final String Function() _readToday;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, loadFailureMessage: () => null));
    try {
      final overviewRequest = _debtsRepository.loadOverview();
      final personsRequest = _personsRepository.list();
      await Future.wait([overviewRequest, personsRequest]);
      final overview = await overviewRequest;
      final persons = await personsRequest;
      if (isClosed) return;
      emit(state.copyWith(
        balances: overview.balances,
        openDebts: overview.openDebts,
        settledDebts: overview.settledDebts,
        persons: persons,
        isLoading: false,
        hasLoaded: true,
        selectedPersonId: () => persons.any((person) => person.id == state.selectedPersonId) ? state.selectedPersonId : null,
      ));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoading: false, loadFailureMessage: () => failure.message));
    }
  }

  void selectPerson(String? personId) => emit(state.copyWith(selectedPersonId: () => personId));

  void selectDirection(DebtDirection direction) => emit(state.copyWith(direction: direction));

  void selectCreatedOn(String createdOn) => emit(state.copyWith(createdOn: createdOn));

  Future<bool> createDebt({required String amountText, required String reasonText}) async {
    if (state.isSubmitting) return false;
    final draftOutcome = buildDebtDraft(
      personId: state.selectedPersonId,
      direction: state.direction,
      amountText: amountText,
      reasonText: reasonText,
      createdOn: state.createdOn,
    );
    switch (draftOutcome) {
      case RejectedDebtDraft(:final errorMessage):
        emit(state.copyWith(formErrorMessage: () => errorMessage));
        return false;
      case AcceptedDebtDraft(:final draft):
        emit(state.copyWith(isSubmitting: true, pageErrorMessage: () => null));
        try {
          await _debtsRepository.create(draft);
        } on KairosApiFailure catch (failure) {
          if (!isClosed) {
            emit(state.copyWith(isSubmitting: false, formErrorMessage: () => creationFailureMessage, pageErrorMessage: () => failure.message));
          }
          return false;
        }
        if (!isClosed) emit(state.copyWith(isSubmitting: false, formErrorMessage: () => null));
        await _refreshDebts();
        return true;
    }
  }

  Future<void> settleDebt(String debtId) async {
    if (state.settlingDebtId != null) return;
    emit(state.copyWith(settlingDebtId: () => debtId, pageErrorMessage: () => null));
    try {
      await _debtsRepository.settle(debtId, settledOn: _readToday());
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(settlingDebtId: () => null, pageErrorMessage: () => failure.message));
      return;
    }
    await _refreshDebts();
    if (!isClosed) emit(state.copyWith(settlingDebtId: () => null));
  }

  Future<void> _refreshDebts() async {
    try {
      final overview = await _debtsRepository.loadOverview();
      if (!isClosed) {
        emit(state.copyWith(balances: overview.balances, openDebts: overview.openDebts, settledDebts: overview.settledDebts));
      }
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(pageErrorMessage: () => failure.message));
    }
  }
}
