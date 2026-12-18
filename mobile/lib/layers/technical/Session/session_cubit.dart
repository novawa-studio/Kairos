import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';
import 'package:kairos/layers/technical/Session/session_store.dart';
import 'package:kairos/layers/technical/Session/session_user.dart';

sealed class SessionState extends Equatable {
  const SessionState();

  @override
  List<Object?> get props => [];
}

class SessionRestoring extends SessionState {
  const SessionRestoring();
}

class SessionSignedOut extends SessionState {
  const SessionSignedOut({this.notice});

  final String? notice;

  @override
  List<Object?> get props => [notice];
}

class SessionSignedIn extends SessionState {
  const SessionSignedIn(this.user);

  final SessionUser user;

  @override
  List<Object?> get props => [user];
}

class AccessTokenHolder {
  String? accessToken;
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._sessionStore,
    required this._sessionRepository,
    required this._accessTokenHolder,
    required Stream<void> expiredSessions,
  }) : super(const SessionRestoring()) {
    _expiredSessionsSubscription = expiredSessions.listen((_) => expire());
  }

  static const String expiredNotice = 'Votre session a expiré. Reconnectez-vous.';

  final SessionStore _sessionStore;
  final SessionRepository _sessionRepository;
  final AccessTokenHolder _accessTokenHolder;
  late final StreamSubscription<void> _expiredSessionsSubscription;

  SessionUser? get signedInUser => switch (state) {
        SessionSignedIn(:final user) => user,
        _ => null,
      };

  Future<void> restore() async {
    final storedSession = await _sessionStore.read();
    if (storedSession == null) {
      emit(const SessionSignedOut());
      return;
    }
    _accessTokenHolder.accessToken = storedSession.accessToken;
    emit(SessionSignedIn(storedSession.user));
    try {
      final refreshedUser = await _sessionRepository.fetchCurrentUser();
      await _sessionStore.write(StoredSession(accessToken: storedSession.accessToken, user: refreshedUser));
      if (!isClosed && state is SessionSignedIn) {
        emit(SessionSignedIn(refreshedUser));
      }
    } on KairosApiFailure catch (failure) {
      if (failure.isUnauthorized) {
        await expire();
      }
    }
  }

  Future<void> start(StoredSession session) async {
    _accessTokenHolder.accessToken = session.accessToken;
    await _sessionStore.write(session);
    emit(SessionSignedIn(session.user));
  }

  Future<void> signOut() async {
    try {
      await _sessionRepository.signOut();
    } on KairosApiFailure {
      _accessTokenHolder.accessToken = null;
    }
    await _forget();
    emit(const SessionSignedOut());
  }

  Future<void> expire() async {
    if (state is! SessionSignedIn) {
      return;
    }
    await _forget();
    emit(const SessionSignedOut(notice: expiredNotice));
  }

  Future<void> _forget() async {
    _accessTokenHolder.accessToken = null;
    await _sessionStore.clear();
  }

  @override
  Future<void> close() async {
    await _expiredSessionsSubscription.cancel();
    return super.close();
  }
}
