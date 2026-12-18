import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

typedef AccessTokenReader = String? Function();

class KairosApi {
  KairosApi({
    required this.baseUri,
    required this._httpClient,
    required this._readAccessToken,
    this.requestTimeout = const Duration(seconds: 45),
  });

  final Uri baseUri;
  final Duration requestTimeout;
  final http.Client _httpClient;
  final AccessTokenReader _readAccessToken;
  final StreamController<void> _expiredSessions = StreamController<void>.broadcast();

  Stream<void> get expiredSessions => _expiredSessions.stream;

  Uri resolve(String path, [Map<String, Object?>? query]) {
    final queryParameters = <String, dynamic>{};
    query?.forEach((name, value) {
      if (value == null) return;
      queryParameters[name] = value is Iterable ? value.map((element) => '$element').toList() : '$value';
    });
    final resolved = baseUri.resolve(path);
    return queryParameters.isEmpty ? resolved : resolved.replace(queryParameters: queryParameters);
  }

  Future<dynamic> getJson(String path, {Map<String, Object?>? query}) => _send('GET', path, query: query);

  Future<dynamic> postJson(String path, [Object? body]) => _send('POST', path, body: body ?? const <String, Object?>{});

  Future<dynamic> patchJson(String path, Object? body) => _send('PATCH', path, body: body);

  Future<dynamic> putJson(String path, Object? body) => _send('PUT', path, body: body);

  Future<dynamic> delete(String path, {Object? body, Map<String, Object?>? query}) => _send('DELETE', path, body: body, query: query);

  Future<dynamic> postMultipart(
    String path, {
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
    required String contentType,
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest('POST', resolve(path))
      ..headers.addAll(_headers(withJsonBody: false))
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes(fileField, fileBytes, filename: fileName, contentType: MediaType.parse(contentType)));
    return _read(() => _httpClient.send(request).then(http.Response.fromStream));
  }

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, Object?>? query}) {
    final request = http.Request(method, resolve(path, query))..headers.addAll(_headers(withJsonBody: body != null));
    if (body != null) {
      request.body = jsonEncode(body);
    }
    return _read(() => _httpClient.send(request).then(http.Response.fromStream));
  }

  Map<String, String> _headers({required bool withJsonBody}) {
    final accessToken = _readAccessToken();
    return {
      HttpHeaders.acceptHeader: 'application/json',
      if (withJsonBody) HttpHeaders.contentTypeHeader: 'application/json',
      if (accessToken != null) HttpHeaders.authorizationHeader: 'Bearer $accessToken',
    };
  }

  Future<dynamic> _read(Future<http.Response> Function() sendRequest) async {
    final bool sentWithToken = _readAccessToken() != null;
    final http.Response response;
    try {
      response = await sendRequest().timeout(requestTimeout);
    } on SocketException {
      throw const KairosApiFailure.unreachable();
    } on http.ClientException {
      throw const KairosApiFailure.unreachable();
    } on TimeoutException {
      throw const KairosApiFailure.unreachable();
    } on HandshakeException {
      throw const KairosApiFailure.unreachable();
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    }
    if (response.statusCode == 401 && sentWithToken) {
      _expiredSessions.add(null);
    }
    final failureBody = _failureBodyOf(response);
    throw KairosApiFailure(
      statusCode: response.statusCode,
      message: _failureMessageOf(failureBody) ?? _fallbackMessageOf(response.statusCode),
      details: failureBody?['data'] is Map<String, dynamic> ? failureBody!['data'] as Map<String, dynamic> : const {},
    );
  }

  Map<String, dynamic>? _failureBodyOf(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  String? _failureMessageOf(Map<String, dynamic>? failureBody) {
    final statusMessage = failureBody?['statusMessage'] ?? failureBody?['message'];
    return statusMessage is String && statusMessage.trim().isNotEmpty ? statusMessage : null;
  }

  String _fallbackMessageOf(int statusCode) => switch (statusCode) {
        401 => 'Authentification requise',
        403 => 'Action non autorisée.',
        404 => 'Introuvable.',
        413 => 'Fichier trop volumineux.',
        >= 500 => 'Kairos rencontre un problème. Réessayez dans un instant.',
        _ => 'Une erreur est survenue.',
      };

  Future<void> close() async {
    await _expiredSessions.close();
    _httpClient.close();
  }
}
