import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';
import 'package:kairos/layers/technical/Session/session_store.dart';
import 'package:kairos/layers/technical/Session/session_user.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

const SessionUser testMember = SessionUser(id: 'member-id', email: 'member@example.com', displayName: 'Noé Membre', isAdmin: false);
const SessionUser testAdministrator = SessionUser(id: 'admin-id', email: 'admin@example.com', displayName: 'Admin', isAdmin: true);

class RecordedRequest {
  const RecordedRequest({required this.method, required this.path, required this.query, required this.body});

  final String method;
  final String path;
  final Map<String, List<String>> query;
  final Object? body;
}

typedef FakeApiHandler = Object? Function(RecordedRequest request);

class FakeApiResponse {
  const FakeApiResponse(this.statusCode, [this.body]);

  final int statusCode;
  final Object? body;
}

class FakeKairosServer {
  FakeKairosServer(this._handle);

  final FakeApiHandler _handle;
  final List<RecordedRequest> requests = [];

  Iterable<RecordedRequest> requestsTo(String method, String path) =>
      requests.where((request) => request.method == method && request.path == path);

  http.Client get httpClient => MockClient((request) async {
        final recordedRequest = RecordedRequest(
          method: request.method,
          path: request.url.path,
          query: request.url.queryParametersAll,
          body: request.body.isEmpty || !(request.headers['content-type'] ?? '').contains('json') ? request.body : jsonDecode(request.body),
        );
        requests.add(recordedRequest);
        final answer = _handle(recordedRequest);
        if (answer is FakeApiResponse) {
          final body = answer.body is String
              ? jsonEncode({'statusCode': answer.statusCode, 'statusMessage': answer.body})
              : (answer.body == null ? '' : jsonEncode(answer.body));
          return http.Response.bytes(utf8.encode(body), answer.statusCode, headers: {'content-type': 'application/json'});
        }
        return http.Response.bytes(utf8.encode(answer == null ? '' : jsonEncode(answer)), answer == null ? 204 : 200,
            headers: {'content-type': 'application/json'});
      });
}

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([this.storedSession]);

  StoredSession? storedSession;

  @override
  Future<StoredSession?> read() async => storedSession;

  @override
  Future<void> write(StoredSession session) async => storedSession = session;

  @override
  Future<void> clear() async => storedSession = null;
}

KairosDependencies buildTestDependencies(FakeKairosServer server, {BrowserAuthentication? authenticateInBrowser}) {
  final accessTokenHolder = AccessTokenHolder()..accessToken = 'kairos_test_token';
  final baseUri = Uri.parse('https://kairos.test/');
  final api = KairosApi(baseUri: baseUri, httpClient: server.httpClient, readAccessToken: () => accessTokenHolder.accessToken);
  return KairosDependencies(
    api: api,
    sessionStore: InMemorySessionStore(),
    sessionRepository: SessionRepository(api: api, deviceName: 'Test'),
    novawaAuthorizer: NovawaAuthorizer(
      baseUri: baseUri,
      authenticateInBrowser: authenticateInBrowser ?? (startUrl, callbackScheme) async => throw UnimplementedError(),
    ),
    accessTokenHolder: accessTokenHolder,
  );
}

Future<void> pumpKairosScreen(
  WidgetTester tester,
  Widget screen, {
  required FakeKairosServer server,
  SessionUser user = testMember,
  String initialLocation = '/test',
  List<RouteBase> extraRoutes = const [],
}) async {
  await initializeDateFormatting('fr_FR');
  final dependencies = buildTestDependencies(server);
  final sessionCubit = dependencies.createSessionCubit();
  await sessionCubit.start(StoredSession(accessToken: 'kairos_test_token', user: user));
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: initialLocation.split('?').first, builder: (context, routerState) => screen),
      ...extraRoutes,
    ],
    errorBuilder: (context, routerState) => Scaffold(body: Text('page ${routerState.uri}')),
  );
  addTearDown(router.dispose);
  addTearDown(sessionCubit.close);
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<KairosDependencies>.value(value: dependencies),
        RepositoryProvider<KairosApi>.value(value: dependencies.api),
      ],
      child: BlocProvider<SessionCubit>.value(
        value: sessionCubit,
        child: MaterialApp.router(
          theme: buildKairosTheme(),
          locale: const Locale('fr', 'FR'),
          supportedLocales: const [Locale('fr', 'FR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
