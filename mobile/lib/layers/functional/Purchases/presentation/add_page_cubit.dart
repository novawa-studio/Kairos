import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Purchases/data/purchases_repository.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';

class AddPageState extends Equatable {
  const AddPageState({this.requestedTab, this.isPhotoRecognitionAvailable = true});

  final AddProductTab? requestedTab;
  final bool isPhotoRecognitionAvailable;

  List<AddProductTab> get availableTabs =>
      buildAddModeTabs(cameraScanAvailable: true, photoRecognitionAvailable: isPhotoRecognitionAvailable);

  AddProductTab get displayedTab => resolveDisplayedAddTab(requestedTab, availableTabs);

  @override
  List<Object?> get props => [requestedTab, isPhotoRecognitionAvailable];
}

class AddPageCubit extends Cubit<AddPageState> {
  AddPageCubit(this._purchasesRepository, {AddProductTab? requestedTab}) : super(AddPageState(requestedTab: requestedTab));

  final PurchasesRepository _purchasesRepository;

  Future<void> load() async {
    final isPhotoRecognitionAvailable = await _purchasesRepository.isPhotoRecognitionAvailable();
    if (!isClosed) {
      emit(AddPageState(requestedTab: state.requestedTab, isPhotoRecognitionAvailable: isPhotoRecognitionAvailable));
    }
  }

  void selectTab(AddProductTab? requestedTab) =>
      emit(AddPageState(requestedTab: requestedTab, isPhotoRecognitionAvailable: state.isPhotoRecognitionAvailable));
}
