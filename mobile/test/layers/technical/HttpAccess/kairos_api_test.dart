import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

KairosApi apiAnswering(http.Response Function(http.Request request) answer, {String? accessToken}) => KairosApi(
      baseUri: Uri.parse('https://kairos.test/'),
      httpClient: MockClient((request) async => answer(request)),
      readAccessToken: () => accessToken,
    );

http.Response jsonResponse(Object body, int statusCode) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), statusCode, headers: {'content-type': 'application/json'});

void main() {
  test('sends the bearer token, the JSON body and repeated query values', () async {
    late http.Request sentRequest;
    final api = apiAnswering((request) {
      sentRequest = request;
      return jsonResponse({'ok': true}, 200);
    }, accessToken: 'kairos_token');

    await api.postJson('/api/stock-items', {'label': 'Cave'});
    await api.getJson('/api/stock-items', query: {'status': ['in-stock', 'in-transit'], 'search': null});

    expect(sentRequest.headers['authorization'], 'Bearer kairos_token');
    expect(sentRequest.url.queryParametersAll['status'], ['in-stock', 'in-transit']);
    expect(sentRequest.url.queryParameters.containsKey('search'), isFalse);
  });

  test('raises the French status message of a refused request', () async {
    final api = apiAnswering((request) => jsonResponse({'statusCode': 409, 'statusMessage': 'Un emplacement porte déjà ce nom'}, 409));

    await expectLater(
      api.postJson('/api/locations', {'label': 'Cave'}),
      throwsA(isA<KairosApiFailure>().having((failure) => failure.message, 'message', 'Un emplacement porte déjà ce nom')),
    );
  });

  test('keeps the data sent with a refusal', () async {
    final api = apiAnswering((request) => jsonResponse({'statusCode': 429, 'statusMessage': 'Trop tôt', 'data': {'remainingMinutes': 4}}, 429));

    await expectLater(
      api.postJson('/api/products/abc/refresh-prices', null),
      throwsA(isA<KairosApiFailure>().having((failure) => failure.details['remainingMinutes'], 'remainingMinutes', 4)),
    );
  });

  test('announces an expired session when a token is refused', () async {
    final api = apiAnswering((request) => jsonResponse({'statusCode': 401, 'statusMessage': 'Authentification requise'}, 401), accessToken: 'kairos_old');
    final expiredSessions = expectLater(api.expiredSessions, emits(null));

    await expectLater(api.getJson('/api/auth/me'), throwsA(isA<KairosApiFailure>()));
    await expiredSessions;
  });

  test('describes an unreachable server', () async {
    final api = KairosApi(
      baseUri: Uri.parse('https://kairos.test/'),
      httpClient: MockClient((request) async => throw http.ClientException('offline')),
      readAccessToken: () => null,
    );

    await expectLater(api.getJson('/api/health'), throwsA(isA<KairosApiFailure>().having((failure) => failure.isUnreachable, 'unreachable', isTrue)));
  });

  test('answers null for an empty success', () async {
    final api = apiAnswering((request) => http.Response('', 204));

    expect(await api.delete('/api/locations/abc'), isNull);
  });
}
