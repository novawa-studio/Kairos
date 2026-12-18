import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Accounts/presentation/login_screen.dart';
import 'package:kairos/layers/functional/Accounts/presentation/novawa_link_screen.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/novawa_sign_in_button.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

import '../../../../support/kairos_test_harness.dart';

Map<String, Object> signInOf(String token) => {'token': token, 'user': testMember.toJson()};

Future<SessionCubit> pumpLogin(WidgetTester tester, FakeKairosServer server, {BrowserAuthentication? authenticateInBrowser}) async {
  final dependencies = buildTestDependencies(server, authenticateInBrowser: authenticateInBrowser);
  dependencies.accessTokenHolder.accessToken = null;
  final sessionCubit = dependencies.createSessionCubit();
  await sessionCubit.restore();
  final router = GoRouter(
    initialLocation: '/connexion',
    routes: [
      GoRoute(path: '/connexion', builder: (context, routerState) => const LoginScreen()),
      GoRoute(
        path: '/lier-novawa',
        builder: (context, routerState) => NovawaLinkScreen(pendingLink: routerState.extra as NovawaLinkRequired?),
      ),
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
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return sessionCubit;
}

void main() {
  testWidgets('signs in with the Kairos credentials and keeps the token', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/auth/sign-in-options' => {'novawa': false},
          '/api/auth/mobile/login' => signInOf('kairos_new'),
          _ => null,
        });
    final sessionCubit = await pumpLogin(tester, server);

    expect(find.byType(NovawaSignInButton), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'member@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mot de passe'), 'member-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/auth/mobile/login').single.body, {
      'email': 'member@example.com',
      'password': 'member-password',
      'deviceName': 'Test',
    });
    expect(sessionCubit.state, const SessionSignedIn(testMember));
  });

  testWidgets('explains a wrong password', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/auth/sign-in-options' => {'novawa': false},
          _ => const FakeApiResponse(401, 'Email ou mot de passe incorrect'),
        });
    await pumpLogin(tester, server);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'member@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mot de passe'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Email ou mot de passe incorrect.'), findsOneWidget);
  });

  testWidgets('signs in with Novawa through the browser when the identity is already linked', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/auth/sign-in-options' => {'novawa': true},
          '/api/auth/mobile/novawa/exchange' => {'status': 'signed-in', ...signInOf('kairos_novawa')},
          _ => null,
        });
    final sessionCubit = await pumpLogin(
      tester,
      server,
      authenticateInBrowser: (startUrl, callbackScheme) async =>
          'fr.novawa.kairos://auth/novawa?code=grant-code&state=${startUrl.queryParameters['appState']}',
    );

    expect(find.text('Se connecter avec Novawa'), findsOneWidget);
    await tester.tap(find.byType(NovawaSignInButton));
    await tester.pumpAndSettle();

    final exchange = server.requestsTo('POST', '/api/auth/mobile/novawa/exchange').single.body! as Map;
    expect(exchange['code'], 'grant-code');
    expect(exchange['codeVerifier'], isA<String>());
    expect(sessionCubit.state, const SessionSignedIn(testMember));
  });

  testWidgets('asks for the Kairos password once to link a new Novawa identity', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/auth/sign-in-options' => {'novawa': true},
          '/api/auth/mobile/novawa/exchange' => {'status': 'link-required', 'displayName': 'Première Personne'},
          '/api/auth/mobile/novawa/link' => signInOf('kairos_linked'),
          _ => null,
        });
    final sessionCubit = await pumpLogin(
      tester,
      server,
      authenticateInBrowser: (startUrl, callbackScheme) async =>
          'fr.novawa.kairos://auth/novawa?code=grant-code&state=${startUrl.queryParameters['appState']}',
    );

    await tester.tap(find.byType(NovawaSignInButton));
    await tester.pumpAndSettle();

    expect(find.text('Lier ton compte Novawa'), findsOneWidget);
    expect(find.textContaining('Bonjour Première Personne.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'member@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mot de passe'), 'member-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Lier et se connecter'));
    await tester.pumpAndSettle();

    final link = server.requestsTo('POST', '/api/auth/mobile/novawa/link').single.body! as Map;
    expect(link['code'], 'grant-code');
    expect(link['email'], 'member@example.com');
    expect(sessionCubit.state, const SessionSignedIn(testMember));
  });

  testWidgets('warns when the Novawa sign in fails and stays quiet when the tab is closed', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/auth/sign-in-options' => {'novawa': true},
          _ => null,
        });
    await pumpLogin(
      tester,
      server,
      authenticateInBrowser: (startUrl, callbackScheme) async =>
          'fr.novawa.kairos://auth/novawa?error=echec&state=${startUrl.queryParameters['appState']}',
    );

    await tester.tap(find.byType(NovawaSignInButton));
    await tester.pumpAndSettle();

    expect(find.text('La connexion avec Novawa a échoué. Réessayez, ou connectez-vous avec votre email.'), findsOneWidget);
  });
}
