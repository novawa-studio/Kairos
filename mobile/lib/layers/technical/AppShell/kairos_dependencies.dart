import 'package:http/http.dart' as http;
import 'package:kairos/layers/technical/AppShell/server_address.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';
import 'package:kairos/layers/technical/Session/session_store.dart';

class KairosDependencies {
  KairosDependencies({
    required this.api,
    required this.sessionStore,
    required this.sessionRepository,
    required this.novawaAuthorizer,
    required this.accessTokenHolder,
  });

  factory KairosDependencies.production() {
    final accessTokenHolder = AccessTokenHolder();
    final api = KairosApi(baseUri: kairosServerUri, httpClient: http.Client(), readAccessToken: () => accessTokenHolder.accessToken);
    return KairosDependencies(
      api: api,
      sessionStore: SecureSessionStore(),
      sessionRepository: SessionRepository(api: api, deviceName: 'Android'),
      novawaAuthorizer: NovawaAuthorizer(baseUri: kairosServerUri),
      accessTokenHolder: accessTokenHolder,
    );
  }

  final KairosApi api;
  final SessionStore sessionStore;
  final SessionRepository sessionRepository;
  final NovawaAuthorizer novawaAuthorizer;
  final AccessTokenHolder accessTokenHolder;

  SessionCubit createSessionCubit() => SessionCubit(
        sessionStore: sessionStore,
        sessionRepository: sessionRepository,
        accessTokenHolder: accessTokenHolder,
        expiredSessions: api.expiredSessions,
      );
}
