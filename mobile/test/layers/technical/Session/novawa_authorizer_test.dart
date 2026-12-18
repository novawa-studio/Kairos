import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';

void main() {
  final baseUri = Uri.parse('https://kairos.test/');

  test('starts the mobile Novawa sign in on the Kairos server with an S256 challenge of its verifier', () async {
    late Uri openedUrl;
    late String listenedScheme;
    final authorizer = NovawaAuthorizer(
      baseUri: baseUri,
      authenticateInBrowser: (startUrl, callbackScheme) async {
        openedUrl = startUrl;
        listenedScheme = callbackScheme;
        return 'fr.novawa.kairos://auth/novawa?code=grant-code&state=${startUrl.queryParameters['appState']}';
      },
    );

    final authorization = await authorizer.authorize();

    expect(openedUrl.path, '/auth/novawa/login');
    expect(openedUrl.queryParameters['client'], 'mobile');
    expect(openedUrl.queryParameters['challenge'], pkceS256ChallengeOf(authorization.codeVerifier));
    expect(openedUrl.queryParameters['challenge'], matches(RegExp(r'^[\w-]{43}$')));
    expect(openedUrl.queryParameters['appState'], matches(RegExp(r'^[\w-]{16,128}$')));
    expect(listenedScheme, 'fr.novawa.kairos');
    expect(authorization.grantCode, 'grant-code');
    expect(authorization.codeVerifier.length, inInclusiveRange(43, 128));
  });

  test('computes the RFC 7636 example challenge', () {
    expect(pkceS256ChallengeOf('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'), 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
  });

  test('refuses an answer whose state was not issued by the app', () async {
    final authorizer = NovawaAuthorizer(
      baseUri: baseUri,
      authenticateInBrowser: (startUrl, callbackScheme) async => 'fr.novawa.kairos://auth/novawa?code=grant-code&state=forged-state-1234567',
    );

    expect(authorizer.authorize(), throwsA(isA<NovawaAuthorizationFailed>()));
  });

  test('reports a failed sign in sent back by the server', () async {
    final authorizer = NovawaAuthorizer(
      baseUri: baseUri,
      authenticateInBrowser: (startUrl, callbackScheme) async =>
          'fr.novawa.kairos://auth/novawa?error=echec&state=${startUrl.queryParameters['appState']}',
    );

    expect(authorizer.authorize(), throwsA(isA<NovawaAuthorizationFailed>()));
  });

  test('tells a closed browser tab apart from a failure', () async {
    final authorizer = NovawaAuthorizer(
      baseUri: baseUri,
      authenticateInBrowser: (startUrl, callbackScheme) async => throw PlatformException(code: 'CANCELED'),
    );

    expect(authorizer.authorize(), throwsA(isA<NovawaAuthorizationCancelled>()));
  });
}
