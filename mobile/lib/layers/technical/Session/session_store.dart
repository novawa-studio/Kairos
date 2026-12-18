import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kairos/layers/technical/Session/session_user.dart';

class StoredSession {
  const StoredSession({required this.accessToken, required this.user});

  final String accessToken;
  final SessionUser user;
}

abstract class SessionStore {
  Future<StoredSession?> read();
  Future<void> write(StoredSession session);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? secureStorage]) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const String _accessTokenKey = 'kairos.accessToken';
  static const String _userKey = 'kairos.user';

  final FlutterSecureStorage _secureStorage;

  @override
  Future<StoredSession?> read() async {
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
    final userJson = await _secureStorage.read(key: _userKey);
    if (accessToken == null || userJson == null) {
      return null;
    }
    return StoredSession(accessToken: accessToken, user: SessionUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>));
  }

  @override
  Future<void> write(StoredSession session) async {
    await _secureStorage.write(key: _accessTokenKey, value: session.accessToken);
    await _secureStorage.write(key: _userKey, value: jsonEncode(session.user.toJson()));
  }

  @override
  Future<void> clear() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _userKey);
  }
}
