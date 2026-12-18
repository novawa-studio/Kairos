import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class LabelledRowsState extends Equatable {
  const LabelledRowsState({
    this.rows = const [],
    this.isLoading = true,
    this.loadFailureMessage,
    this.mutationFailureMessage,
    this.editedRowId,
    this.isMutating = false,
  });

  final List<LabelledRow> rows;
  final bool isLoading;
  final String? loadFailureMessage;
  final String? mutationFailureMessage;
  final String? editedRowId;
  final bool isMutating;

  LabelledRowsState copyWith({
    List<LabelledRow>? rows,
    bool? isLoading,
    String? Function()? loadFailureMessage,
    String? Function()? mutationFailureMessage,
    String? Function()? editedRowId,
    bool? isMutating,
  }) =>
      LabelledRowsState(
        rows: rows ?? this.rows,
        isLoading: isLoading ?? this.isLoading,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        mutationFailureMessage: mutationFailureMessage == null ? this.mutationFailureMessage : mutationFailureMessage(),
        editedRowId: editedRowId == null ? this.editedRowId : editedRowId(),
        isMutating: isMutating ?? this.isMutating,
      );

  @override
  List<Object?> get props => [rows, isLoading, loadFailureMessage, mutationFailureMessage, editedRowId, isMutating];
}

class LabelledRowsCubit extends Cubit<LabelledRowsState> {
  LabelledRowsCubit(this._repository) : super(const LabelledRowsState());

  final LabelledRowsRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, loadFailureMessage: () => null));
    try {
      final rows = await _repository.list();
      if (!isClosed) emit(state.copyWith(rows: rows, isLoading: false));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoading: false, loadFailureMessage: () => failure.message));
    }
  }

  Future<bool> create(String text) async {
    if (text.trim().isEmpty) {
      return false;
    }
    return _mutate(() => _repository.create(text));
  }

  void startEditing(String rowId) => emit(state.copyWith(editedRowId: () => rowId));

  void cancelEditing() => emit(state.copyWith(editedRowId: () => null));

  Future<void> rename(String rowId, String text) async {
    if (await _mutate(() => _repository.rename(rowId, text))) {
      if (!isClosed) emit(state.copyWith(editedRowId: () => null));
    }
  }

  Future<void> delete(String rowId) => _mutate(() => _repository.delete(rowId));

  Future<bool> _mutate(Future<Object?> Function() mutation) async {
    emit(state.copyWith(isMutating: true, mutationFailureMessage: () => null));
    try {
      await mutation();
      if (!isClosed) emit(state.copyWith(isMutating: false));
      await load();
      return true;
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isMutating: false, mutationFailureMessage: () => failure.message));
      return false;
    }
  }
}
