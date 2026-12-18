import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_store.dart';
import 'package:kairos/layers/technical/Session/session_user.dart';

sealed class NovawaSignInOutcome {
  const NovawaSignInOutcome();
}

class NovawaSignedIn extends NovawaSignInOutcome {
  const NovawaSignedIn(this.session);

  final StoredSession session;
}

class NovawaLinkRequired extends NovawaSignInOutcome {
  const NovawaLinkRequired({required this.authorization, required this.novawaDisplayName});

  final NovawaAuthorization authorization;
  final String novawaDisplayName;
}

class NovawaLinked extends NovawaSignInOutcome {
  const NovawaLinked();
}

class SessionRepository {
  const SessionRepository({required this._api, required this.deviceName});

  final KairosApi _api;
  final String deviceName;

  Future<bool> isNovawaSignInAvailable() async {
    final signInOptions = await _api.getJson('/api/auth/sign-in-options') as Map<String, dynamic>;
    return signInOptions['novawa'] == true;
  }

  Future<StoredSession> signInWithCredentials(String email, String password) async =>
      _sessionOf(await _api.postJson('/api/auth/mobile/login', {'email': email, 'password': password, 'deviceName': deviceName}));

  Future<NovawaSignInOutcome> exchangeNovawaAuthorization(NovawaAuthorization authorization) async {
    final exchange = await _api.postJson('/api/auth/mobile/novawa/exchange', {
      'code': authorization.grantCode,
      'codeVerifier': authorization.codeVerifier,
      'deviceName': deviceName,
    }) as Map<String, dynamic>;
    return switch (exchange['status']) {
      'link-required' => NovawaLinkRequired(authorization: authorization, novawaDisplayName: exchange['displayName'] as String? ?? ''),
      'linked' => const NovawaLinked(),
      _ => NovawaSignedIn(_sessionOf(exchange)),
    };
  }

  Future<StoredSession> linkNovawaWithCredentials(NovawaAuthorization authorization, String email, String password) async =>
      _sessionOf(await _api.postJson('/api/auth/mobile/novawa/link', {
        'code': authorization.grantCode,
        'codeVerifier': authorization.codeVerifier,
        'email': email,
        'password': password,
        'deviceName': deviceName,
      }));

  Future<StoredSession> acceptInvitation({
    required String invitationCode,
    required String email,
    required String displayName,
    required String password,
  }) async =>
      _sessionOf(await _api.postJson('/api/auth/mobile/invitations/${Uri.encodeComponent(invitationCode)}/accept', {
        'email': email,
        'displayName': displayName,
        'password': password,
        'deviceName': deviceName,
      }));

  Future<bool> isInvitationAvailable(String invitationCode) async {
    await _api.getJson('/api/invitations/${Uri.encodeComponent(invitationCode)}');
    return true;
  }

  Future<SessionUser> fetchCurrentUser() async => SessionUser.fromJson(await _api.getJson('/api/auth/me') as Map<String, dynamic>);

  Future<void> signOut() => _api.postJson('/api/auth/mobile/logout');

  StoredSession _sessionOf(Object? signInResponse) {
    final signIn = signInResponse! as Map<String, dynamic>;
    return StoredSession(accessToken: signIn['token'] as String, user: SessionUser.fromJson(signIn['user'] as Map<String, dynamic>));
  }
}
