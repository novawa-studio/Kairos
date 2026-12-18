import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Sales/data/sales_repository.dart';
import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class SalesState extends Equatable {
  const SalesState({this.sales = const [], this.isLoading = true, this.loadFailureMessage});

  final List<SaleSummary> sales;
  final bool isLoading;
  final String? loadFailureMessage;

  @override
  List<Object?> get props => [sales, isLoading, loadFailureMessage];
}

class SalesCubit extends Cubit<SalesState> {
  SalesCubit(this._repository) : super(const SalesState());

  final SalesRepository _repository;

  Future<void> load() async {
    emit(SalesState(sales: state.sales));
    try {
      final sales = await _repository.listSales();
      if (!isClosed) emit(SalesState(sales: sales, isLoading: false));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(SalesState(sales: state.sales, isLoading: false, loadFailureMessage: failure.message));
    }
  }

  Future<String?> cancelSale(String saleId) async {
    try {
      await _repository.cancelSale(saleId);
    } on KairosApiFailure catch (failure) {
      return failure.message;
    }
    if (!isClosed) await load();
    return null;
  }
}
