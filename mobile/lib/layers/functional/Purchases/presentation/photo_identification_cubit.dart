import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/data/scan_repository.dart';
import 'package:kairos/layers/functional/Purchases/domain/scan_identification.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class PhotoIdentificationState extends Equatable {
  const PhotoIdentificationState({
    this.isAnalysing = false,
    this.errorMessage,
    this.candidates = const [],
    this.autoPickedProduct,
    this.degradedMessages = const [],
    this.unavailableSources = const [],
    this.hasAnalysed = false,
    this.uploadFingerprint,
    this.pickedProductIds = const [],
  });

  final bool isAnalysing;
  final String? errorMessage;
  final List<ProductCandidate> candidates;
  final ProductReference? autoPickedProduct;
  final List<String> degradedMessages;
  final List<String> unavailableSources;
  final bool hasAnalysed;
  final String? uploadFingerprint;
  final List<String> pickedProductIds;

  String? get unavailableSourcesMessage => describeUnavailablePhotoSources(unavailableSources);

  bool get showsNoRecognitionNotice => autoPickedProduct == null && hasAnalysed && candidates.isEmpty;

  bool get showsPicker => hasAnalysed && autoPickedProduct == null;

  PhotoIdentificationState copyWith({
    ValueGetter<ProductReference?>? autoPickedProduct,
    List<String>? pickedProductIds,
  }) =>
      PhotoIdentificationState(
        isAnalysing: isAnalysing,
        errorMessage: errorMessage,
        candidates: candidates,
        autoPickedProduct: autoPickedProduct == null ? this.autoPickedProduct : autoPickedProduct(),
        degradedMessages: degradedMessages,
        unavailableSources: unavailableSources,
        hasAnalysed: hasAnalysed,
        uploadFingerprint: uploadFingerprint,
        pickedProductIds: pickedProductIds ?? this.pickedProductIds,
      );

  @override
  List<Object?> get props => [
        isAnalysing, errorMessage, candidates, autoPickedProduct, degradedMessages, unavailableSources, hasAnalysed, uploadFingerprint,
        pickedProductIds,
      ];
}

class PhotoIdentificationCubit extends Cubit<PhotoIdentificationState> {
  PhotoIdentificationCubit(this._scanRepository) : super(const PhotoIdentificationState());

  final ScanRepository _scanRepository;

  void startCapture() {
    if (!state.isAnalysing) {
      emit(const PhotoIdentificationState());
    }
  }

  void reportCaptureFailure(String failureMessage) {
    if (!state.isAnalysing) {
      emit(PhotoIdentificationState(errorMessage: failureMessage));
    }
  }

  Future<ProductReference?> analyse(List<int> photoBytes) async {
    if (state.isAnalysing) {
      return null;
    }
    emit(const PhotoIdentificationState(isAnalysing: true));
    try {
      final identification = await _scanRepository.identifyPhoto(photoBytes);
      if (isClosed) return null;
      final autoPickedProduct = identification.autoPickedProduct;
      emit(PhotoIdentificationState(
        candidates: identification.candidates,
        autoPickedProduct: autoPickedProduct,
        degradedMessages: describeDegradedReasons(identification.degradedReasons),
        unavailableSources: identification.unavailableSources,
        hasAnalysed: true,
        uploadFingerprint: identification.uploadFingerprint,
        pickedProductIds: autoPickedProduct == null ? const [] : [autoPickedProduct.id],
      ));
      return autoPickedProduct;
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(PhotoIdentificationState(errorMessage: failure.message));
      return null;
    }
  }

  String? rejectAutoPick() {
    final autoPickedProduct = state.autoPickedProduct;
    if (autoPickedProduct == null) {
      return null;
    }
    emit(state.copyWith(
      autoPickedProduct: () => null,
      pickedProductIds: [for (final productId in state.pickedProductIds) if (productId != autoPickedProduct.id) productId],
    ));
    return autoPickedProduct.id;
  }

  void recordPick(ProductReference product) => emit(state.copyWith(
        pickedProductIds: [for (final productId in state.pickedProductIds) if (productId != product.id) productId, product.id],
      ));

  Future<void> confirmPurchasedPick(List<String> purchasedProductIds) async {
    final purchasedPickedProductId = state.pickedProductIds.where(purchasedProductIds.contains).firstOrNull;
    final uploadFingerprint = state.uploadFingerprint;
    if (purchasedPickedProductId == null) {
      return;
    }
    emit(state.copyWith(pickedProductIds: const []));
    if (uploadFingerprint == null) {
      return;
    }
    await _scanRepository.confirmPhoto(uploadFingerprint: uploadFingerprint, productId: purchasedPickedProductId);
  }
}
