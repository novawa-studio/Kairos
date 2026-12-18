import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';

class LoginState extends Equatable {
  const LoginState({
    this.isNovawaAvailable = false,
    this.isSubmitting = false,
    this.isNovawaInProgress = false,
    this.errorMessage,
    this.novawaFailureMessage,
    this.pendingNovawaLink,
  });

  final bool isNovawaAvailable;
  final bool isSubmitting;
  final bool isNovawaInProgress;
  final String? errorMessage;
  final String? novawaFailureMessage;
  final NovawaLinkRequired? pendingNovawaLink;

  bool get isBusy => isSubmitting || isNovawaInProgress;

  LoginState copyWith({
    bool? isNovawaAvailable,
    bool? isSubmitting,
    bool? isNovawaInProgress,
    String? Function()? errorMessage,
    String? Function()? novawaFailureMessage,
    NovawaLinkRequired? Function()? pendingNovawaLink,
  }) =>
      LoginState(
        isNovawaAvailable: isNovawaAvailable ?? this.isNovawaAvailable,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        isNovawaInProgress: isNovawaInProgress ?? this.isNovawaInProgress,
        errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
        novawaFailureMessage: novawaFailureMessage == null ? this.novawaFailureMessage : novawaFailureMessage(),
        pendingNovawaLink: pendingNovawaLink == null ? this.pendingNovawaLink : pendingNovawaLink(),
      );

  @override
  List<Object?> get props => [isNovawaAvailable, isSubmitting, isNovawaInProgress, errorMessage, novawaFailureMessage, pendingNovawaLink];
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({
    required this._sessionRepository,
    required this._novawaAuthorizer,
    required this._sessionCubit,
  }) : super(const LoginState());

  final SessionRepository _sessionRepository;
  final NovawaAuthorizer _novawaAuthorizer;
  final SessionCubit _sessionCubit;

  Future<void> loadSignInOptions() async {
    try {
      final isNovawaAvailable = await _sessionRepository.isNovawaSignInAvailable();
      if (!isClosed) emit(state.copyWith(isNovawaAvailable: isNovawaAvailable));
    } on KairosApiFailure {
      if (!isClosed) emit(state.copyWith(isNovawaAvailable: false));
    }
  }

  Future<void> signInWithCredentials(String email, String password) async {
    if (state.isBusy) return;
    emit(state.copyWith(isSubmitting: true, errorMessage: () => null, novawaFailureMessage: () => null));
    try {
      final session = await _sessionRepository.signInWithCredentials(email, password);
      await _sessionCubit.start(session);
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(errorMessage: () => describeLoginFailure(failure)));
    } finally {
      if (!isClosed) emit(state.copyWith(isSubmitting: false));
    }
  }

  Future<void> signInWithNovawa() async {
    if (state.isBusy) return;
    emit(state.copyWith(isNovawaInProgress: true, errorMessage: () => null, novawaFailureMessage: () => null));
    try {
      final authorization = await _novawaAuthorizer.authorize();
      final outcome = await _sessionRepository.exchangeNovawaAuthorization(authorization);
      switch (outcome) {
        case NovawaSignedIn(:final session):
          await _sessionCubit.start(session);
        case NovawaLinkRequired():
          if (!isClosed) emit(state.copyWith(pendingNovawaLink: () => outcome));
        case NovawaLinked():
          if (!isClosed) emit(state.copyWith(novawaFailureMessage: () => novawaSignInFailedMessage));
      }
    } on NovawaAuthorizationCancelled {
      if (!isClosed) emit(state.copyWith(novawaFailureMessage: () => null));
    } on NovawaAuthorizationFailed {
      if (!isClosed) emit(state.copyWith(novawaFailureMessage: () => novawaSignInFailedMessage));
    } on KairosApiFailure catch (failure) {
      if (!isClosed) emit(state.copyWith(novawaFailureMessage: () => describeNovawaSignInFailure(failure)));
    } finally {
      if (!isClosed) emit(state.copyWith(isNovawaInProgress: false));
    }
  }

  void forgetPendingNovawaLink() => emit(state.copyWith(pendingNovawaLink: () => null));
}
