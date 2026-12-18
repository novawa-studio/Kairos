import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Deliveries/data/deliveries_repository.dart';
import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class DeliveriesState extends Equatable {
  const DeliveriesState({
    this.deliveries = const Deliveries(),
    this.isLoading = true,
    this.loadFailureMessage,
    this.actionFailureMessage,
    this.runningActionKeys = const {},
  });

  final Deliveries deliveries;
  final bool isLoading;
  final String? loadFailureMessage;
  final String? actionFailureMessage;
  final Set<String> runningActionKeys;

  DeliveriesState copyWith({
    Deliveries? deliveries,
    bool? isLoading,
    String? Function()? loadFailureMessage,
    String? Function()? actionFailureMessage,
    Set<String>? runningActionKeys,
  }) =>
      DeliveriesState(
        deliveries: deliveries ?? this.deliveries,
        isLoading: isLoading ?? this.isLoading,
        loadFailureMessage: loadFailureMessage == null ? this.loadFailureMessage : loadFailureMessage(),
        actionFailureMessage: actionFailureMessage == null ? this.actionFailureMessage : actionFailureMessage(),
        runningActionKeys: runningActionKeys ?? this.runningActionKeys,
      );

  @override
  List<Object?> get props => [deliveries, isLoading, loadFailureMessage, actionFailureMessage, runningActionKeys];
}

class DeliveriesCubit extends Cubit<DeliveriesState> {
  DeliveriesCubit(this._repository) : super(const DeliveriesState());

  final DeliveriesRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, loadFailureMessage: () => null));
    try {
      final deliveries = await _repository.fetchDeliveries();
      if (!isClosed) emit(state.copyWith(deliveries: deliveries, isLoading: false));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(isLoading: false, loadFailureMessage: () => failure.message));
    }
  }

  void clearActionFailure() => emit(state.copyWith(actionFailureMessage: () => null));

  Future<String?> receiveParcel(String purchaseId, String receivedOn) =>
      _runAction(purchaseId, () => _repository.receivePurchase(purchaseId, receivedOn));

  Future<String?> markDelivered(String saleId, String deliveredOn) =>
      _runAction(saleId, () => _repository.markSaleDelivered(saleId, deliveredOn));

  Future<String?> _runAction(String actionKey, Future<void> Function() sendAction) async {
    if (state.runningActionKeys.contains(actionKey)) return null;
    emit(state.copyWith(runningActionKeys: {...state.runningActionKeys, actionKey}, actionFailureMessage: () => null));
    String? failureMessage;
    try {
      await sendAction();
    } on KairosApiFailure catch (failure) {
      failureMessage = failure.message;
    }
    if (isClosed) return failureMessage;
    emit(state.copyWith(
      runningActionKeys: {...state.runningActionKeys}..remove(actionKey),
      actionFailureMessage: () => failureMessage,
    ));
    if (failureMessage == null) {
      await load();
    }
    return failureMessage;
  }
}
