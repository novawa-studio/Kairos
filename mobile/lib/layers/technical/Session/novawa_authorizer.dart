import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

const String mobileCallbackScheme = 'fr.novawa.kairos';

class NovawaAuthorization {
  const NovawaAuthorization({required this.grantCode, required this.codeVerifier});

  final String grantCode;
  final String codeVerifier;
}

class NovawaAuthorizationCancelled implements Exception {
  const NovawaAuthorizationCancelled();
}

class NovawaAuthorizationFailed implements Exception {
  const NovawaAuthorizationFailed();
}

typedef BrowserAuthentication = Future<String> Function(Uri startUrl, String callbackScheme);

class NovawaAuthorizer {
  NovawaAuthorizer({required this.baseUri, BrowserAuthentication? authenticateInBrowser, Random? random})
      : _authenticateInBrowser = authenticateInBrowser ?? _authenticateWithCustomTab,
        _random = random ?? Random.secure();

  final Uri baseUri;
  final BrowserAuthentication _authenticateInBrowser;
  final Random _random;

  Future<NovawaAuthorization> authorize() async {
    final codeVerifier = _randomUrlSafeText(48);
    final appState = _randomUrlSafeText(24);
    final startUrl = baseUri.resolve('/auth/novawa/login').replace(queryParameters: {
      'client': 'mobile',
      'challenge': pkceS256ChallengeOf(codeVerifier),
      'appState': appState,
    });
    final String callbackUrl;
    try {
      callbackUrl = await _authenticateInBrowser(startUrl, mobileCallbackScheme);
    } on PlatformException catch (failure) {
      if (failure.code == 'CANCELED') {
        throw const NovawaAuthorizationCancelled();
      }
      throw const NovawaAuthorizationFailed();
    }
    final callbackParameters = Uri.parse(callbackUrl).queryParameters;
    final grantCode = callbackParameters['code'];
    if (callbackParameters['state'] != appState || grantCode == null || grantCode.isEmpty) {
      throw const NovawaAuthorizationFailed();
    }
    return NovawaAuthorization(grantCode: grantCode, codeVerifier: codeVerifier);
  }

  String _randomUrlSafeText(int byteCount) =>
      base64UrlEncode(List<int>.generate(byteCount, (_) => _random.nextInt(256))).replaceAll('=', '');
}

String pkceS256ChallengeOf(String codeVerifier) =>
    base64UrlEncode(sha256.convert(ascii.encode(codeVerifier)).bytes).replaceAll('=', '');

Future<String> _authenticateWithCustomTab(Uri startUrl, String callbackScheme) =>
    FlutterWebAuth2.authenticate(url: startUrl.toString(), callbackUrlScheme: callbackScheme);
