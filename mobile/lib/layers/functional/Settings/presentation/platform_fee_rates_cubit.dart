import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/data/platform_fee_rates_repository.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class PlatformFeeRatesState extends Equatable {
  const PlatformFeeRatesState({
    this.rates = const [],
    this.isLoading = true,
    this.loadFailureMessage,
    this.draftErrorMessage,
    this.requestErrorMessage,
    this.editedRateId,
    this.isSaving = false,
  });

  final List<PlatformFeeRate> rates;
  final bool isLoading;
  final String? loadFailureMessage;
  final String? draftErrorMessage;
  final String? requestErrorMessage;
  final String? editedRateId;
  final bool isSaving;

  String? get errorMessage => draftErrorMessage ?? requestErrorMessage;

  PlatformFeeRatesState copyWith({
    List<PlatformFeeRate>? rates,
    bool? isLoading,
    String? Function()? loadFailureMessage,
    String? Function()? draftErrorMessage,
    String? Function()? requestErrorMessage,
    String? Function()? editedRateId,
    bool? isSaving,
  }) =>
      PlatformFeeRatesState(
        rates: rates ?? this.rates,
        isLoading: isLoading ?? this.isLoading,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        draftErrorMessage: draftErrorMessage == null ? this.draftErrorMessage : draftErrorMessage(),
        requestErrorMessage: requestErrorMessage == null ? this.requestErrorMessage : requestErrorMessage(),
        editedRateId: editedRateId == null ? this.editedRateId : editedRateId(),
        isSaving: isSaving ?? this.isSaving,
      );

  @override
  List<Object?> get props => [rates, isLoading, loadFailureMessage, draftErrorMessage, requestErrorMessage, editedRateId, isSaving];
}

class PlatformFeeRatesCubit extends Cubit<PlatformFeeRatesState> {
  PlatformFeeRatesCubit(this._repository) : super(const PlatformFeeRatesState());

  final PlatformFeeRatesRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, loadFailureMessage: () => null));
    try {
      final rates = await _repository.list();
      if (!isClosed) emit(state.copyWith(rates: rates, isLoading: false));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoading: false, loadFailureMessage: () => failure.message));
    }
  }

  void startEditing(String rateId) => emit(state.copyWith(editedRateId: () => rateId, draftErrorMessage: () => null));

  void cancelEditing() => emit(state.copyWith(editedRateId: () => null, draftErrorMessage: () => null));

  Future<bool> save(PlatformFeeRateTexts rateTexts) async {
    if (state.isSaving) return false;
    switch (buildPlatformFeeRateDraft(rateTexts)) {
      case RejectedPlatformFeeRateDraft(:final errorMessage):
        emit(state.copyWith(draftErrorMessage: () => errorMessage));
        return false;
      case AcceptedPlatformFeeRateDraft(:final draft):
        final editedRateId = state.editedRateId;
        emit(state.copyWith(draftErrorMessage: () => null, requestErrorMessage: () => null, isSaving: true));
        try {
          if (editedRateId == null) {
            await _repository.create(draft);
          } else {
            await _repository.update(editedRateId, draft);
          }
        } on KairosApiFailure catch (failure) {
          if (!isClosed) emit(state.copyWith(isSaving: false, requestErrorMessage: () => failure.message));
          return false;
        }
        if (!isClosed) emit(state.copyWith(isSaving: false, editedRateId: () => null));
        await load();
        return true;
    }
  }

  Future<void> deleteRate(String rateId) async {
    emit(state.copyWith(
      requestErrorMessage: () => null,
      editedRateId: state.editedRateId == rateId ? () => null : null,
      draftErrorMessage: state.editedRateId == rateId ? () => null : null,
    ));
    try {
      await _repository.delete(rateId);
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(requestErrorMessage: () => failure.message));
      return;
    }
    await load();
  }
}
