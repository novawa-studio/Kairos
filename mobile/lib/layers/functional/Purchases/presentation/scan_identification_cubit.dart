import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/data/scan_repository.dart';
import 'package:kairos/layers/functional/Purchases/domain/barcode.dart';
import 'package:kairos/layers/functional/Purchases/domain/scan_identification.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class ScanIdentificationState extends Equatable {
  const ScanIdentificationState({
    this.isIdentifying = false,
    this.errorMessage,
    this.noticeMessage,
    this.identifiedCandidates = const [],
    this.unavailableSources = const [],
    this.pendingBarcode,
  });

  final bool isIdentifying;
  final String? errorMessage;
  final String? noticeMessage;
  final List<ProductCandidate> identifiedCandidates;
  final List<String> unavailableSources;
  final String? pendingBarcode;

  bool get isUnknownCode => pendingBarcode != null && identifiedCandidates.isEmpty;

  bool get showsPicker => identifiedCandidates.isNotEmpty || pendingBarcode != null;

  String? get unavailableSourcesMessage => describeUnavailableIdentificationSources(unavailableSources);

  ScanIdentificationState copyWith({
    bool? isIdentifying,
    ValueGetter<String?>? errorMessage,
    ValueGetter<String?>? noticeMessage,
    List<ProductCandidate>? identifiedCandidates,
    List<String>? unavailableSources,
    ValueGetter<String?>? pendingBarcode,
  }) =>
      ScanIdentificationState(
        isIdentifying: isIdentifying ?? this.isIdentifying,
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        noticeMessage: noticeMessage == null ? this.noticeMessage : noticeMessage(),
        identifiedCandidates: identifiedCandidates ?? this.identifiedCandidates,
        unavailableSources: unavailableSources ?? this.unavailableSources,
        pendingBarcode: pendingBarcode == null ? this.pendingBarcode : pendingBarcode(),
      );

  @override
  List<Object?> get props => [isIdentifying, errorMessage, noticeMessage, identifiedCandidates, unavailableSources, pendingBarcode];
}

class ScanIdentificationCubit extends Cubit<ScanIdentificationState> {
  ScanIdentificationCubit(this._scanRepository) : super(const ScanIdentificationState());

  final ScanRepository _scanRepository;
  int _latestIdentificationNumber = 0;

  Future<ProductReference?> identify(String rawCode) async {
    final identificationNumber = ++_latestIdentificationNumber;
    final barcode = normalizeBarcode(rawCode.trim());
    if (barcode == null) {
      emit(const ScanIdentificationState(errorMessage: 'Code-barres invalide.'));
      return null;
    }
    emit(const ScanIdentificationState(isIdentifying: true));
    try {
      final identification = await _scanRepository.identifyBarcode(barcode);
      if (identificationNumber != _latestIdentificationNumber || isClosed) {
        return null;
      }
      final knownProduct = identification.knownProduct;
      if (knownProduct != null) {
        emit(const ScanIdentificationState());
        return knownProduct;
      }
      emit(ScanIdentificationState(
        identifiedCandidates: identification.candidates,
        unavailableSources: identification.unavailableSources,
        pendingBarcode: barcode,
      ));
      return null;
    } on KairosApiFailure catch (failure) {
      if (identificationNumber == _latestIdentificationNumber && !isClosed) {
        emit(ScanIdentificationState(errorMessage: failure.message));
      }
      return null;
    }
  }

  Future<void> linkPendingBarcode(ProductReference product) async {
    final barcodeToLink = state.pendingBarcode;
    emit(state.copyWith(errorMessage: () => null, noticeMessage: () => null));
    if (barcodeToLink == null) {
      return;
    }
    try {
      await _scanRepository.linkBarcode(barcodeToLink, product.id);
      if (!isClosed) emit(state.copyWith(noticeMessage: () => 'Code-barres associé.', pendingBarcode: () => null));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(errorMessage: () => 'Le code-barres n’a pas pu être associé : ${failure.message}'));
    }
  }
}
