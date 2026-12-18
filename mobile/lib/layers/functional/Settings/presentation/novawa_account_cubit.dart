import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/functional/Settings/data/account_settings_repository.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';

enum NovawaAvailability { checking, unavailable, available }

class NovawaAccountState extends Equatable {
  const NovawaAccountState({
    this.availability = NovawaAvailability.checking,
    this.linkedAt,
    this.identityFailureMessage,
    this.noticeMessage,
    this.unlinkErrorMessage,
    this.isLinking = false,
    this.isUnlinking = false,
  });

  final NovawaAvailability availability;
  final String? linkedAt;
  final String? identityFailureMessage;
  final String? noticeMessage;
  final String? unlinkErrorMessage;
  final bool isLinking;
  final bool isUnlinking;

  bool get isAvailable => availability == NovawaAvailability.available;

  NovawaAccountState copyWith({
    NovawaAvailability? availability,
    String? Function()? linkedAt,
    String? Function()? identityFailureMessage,
    String? Function()? noticeMessage,
    String? Function()? unlinkErrorMessage,
    bool? isLinking,
    bool? isUnlinking,
  }) =>
      NovawaAccountState(
        availability: availability ?? this.availability,
        linkedAt: linkedAt == null ? this.linkedAt : linkedAt(),
        identityFailureMessage: identityFailureMessage == null ? this.identityFailureMessage : identityFailureMessage(),
        noticeMessage: noticeMessage == null ? this.noticeMessage : noticeMessage(),
        unlinkErrorMessage: unlinkErrorMessage == null ? this.unlinkErrorMessage : unlinkErrorMessage(),
        isLinking: isLinking ?? this.isLinking,
        isUnlinking: isUnlinking ?? this.isUnlinking,
      );

  @override
  List<Object?> get props => [availability, linkedAt, identityFailureMessage, noticeMessage, unlinkErrorMessage, isLinking, isUnlinking];
}

class NovawaAccountCubit extends Cubit<NovawaAccountState> {
  NovawaAccountCubit({
    required this._repository,
    required this._sessionRepository,
    required this._novawaAuthorizer,
    String? initialNotice,
  }) : super(NovawaAccountState(noticeMessage: initialNotice));

  static const int _novawaDisabledStatusCode = 404;

  final AccountSettingsRepository _repository;
  final SessionRepository _sessionRepository;
  final NovawaAuthorizer _novawaAuthorizer;

  Future<void> load() async {
    final bool isNovawaConfigured;
    try {
      isNovawaConfigured = await _sessionRepository.isNovawaSignInAvailable();
    } on KairosApiFailure {
      if (!isClosed) emit(state.copyWith(availability: NovawaAvailability.unavailable));
      return;
    }
    if (!isNovawaConfigured) {
      if (!isClosed) emit(state.copyWith(availability: NovawaAvailability.unavailable));
      return;
    }
    await _refreshIdentity();
  }

  Future<void> linkNovawaAccount() async {
    if (state.isLinking || state.isUnlinking) return;
    emit(state.copyWith(isLinking: true, noticeMessage: () => null, unlinkErrorMessage: () => null));
    try {
      final authorization = await _novawaAuthorizer.authorize();
      final outcome = await _sessionRepository.exchangeNovawaAuthorization(authorization);
      if (outcome is NovawaLinked) {
        await _refreshIdentity();
      } else if (!isClosed) {
        emit(state.copyWith(noticeMessage: () => novawaSignInFailedMessage));
      }
    } on NovawaAuthorizationCancelled {
      return;
    } on NovawaAuthorizationFailed {
      if (!isClosed) emit(state.copyWith(noticeMessage: () => novawaSignInFailedMessage));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(noticeMessage: () => describeNovawaSignInFailure(failure)));
    } finally {
      if (!isClosed) emit(state.copyWith(isLinking: false));
    }
  }

  Future<void> unlinkNovawaAccount() async {
    if (state.isLinking || state.isUnlinking) return;
    emit(state.copyWith(isUnlinking: true, unlinkErrorMessage: () => null));
    try {
      await _repository.unlinkNovawa();
      await _refreshIdentity();
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(unlinkErrorMessage: () => failure.message));
    } finally {
      if (!isClosed) emit(state.copyWith(isUnlinking: false));
    }
  }

  Future<void> _refreshIdentity() async {
    try {
      final linkedAt = await _repository.fetchNovawaLinkedAt();
      if (!isClosed) {
        emit(state.copyWith(availability: NovawaAvailability.available, linkedAt: () => linkedAt, identityFailureMessage: () => null));
      }
    } on KairosApiFailure catch (failure) {
      if (isClosed) return;
      emit(failure.statusCode == _novawaDisabledStatusCode
          ? state.copyWith(availability: NovawaAvailability.unavailable)
          : state.copyWith(availability: NovawaAvailability.available, identityFailureMessage: () => failure.message));
    }
  }
}
