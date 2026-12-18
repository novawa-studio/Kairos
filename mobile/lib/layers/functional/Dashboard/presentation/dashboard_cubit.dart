import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Dashboard/data/dashboard_repository.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_overview.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class DashboardState extends Equatable {
  const DashboardState({this.overview, this.isLoading = true, this.hasFailed = false});

  final DashboardOverview? overview;
  final bool isLoading;
  final bool hasFailed;

  @override
  List<Object?> get props => [overview, isLoading, hasFailed];
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repository) : super(const DashboardState());

  final DashboardRepository _repository;

  Future<void> load() async {
    emit(DashboardState(overview: state.overview));
    try {
      final overview = await _repository.fetchOverview();
      if (!isClosed) emit(DashboardState(overview: overview, isLoading: false));
    } on KairosApiFailure {
      if (!isClosed) emit(const DashboardState(isLoading: false, hasFailed: true));
    }
  }
}
