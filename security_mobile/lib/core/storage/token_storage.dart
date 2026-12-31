import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  final FlutterSecureStorage _storage;

  TokenStorage(this._storage);

  static const _accessTokenKey = 'access_token';
  static const _idTokenKey = 'id_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _cognitoSubjectKey = 'cognito_subject';
  static const _usernameKey = 'username';
  static const _emailKey = 'email';

  Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  Future<String?> getIdToken() async {
    return await _storage.read(key: _idTokenKey);
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  Future<String?> getCognitoSubject() async {
    return await _storage.read(key: _cognitoSubjectKey);
  }

  Future<String?> getUsername() async {
    return await _storage.read(key: _usernameKey);
  }

  Future<String?> getEmail() async {
    return await _storage.read(key: _emailKey);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String idToken,
    required String refreshToken,
    required String cognitoSubject,
    required String username,
    required String email,
  }) async {
    print('[SecurityMobile] TokenStorage.saveTokens - saving tokens: accessToken=${accessToken.isNotEmpty}, idToken=${idToken.isNotEmpty}, refreshToken=${refreshToken.isNotEmpty}');
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _idTokenKey, value: idToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    await _storage.write(key: _cognitoSubjectKey, value: cognitoSubject);
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _emailKey, value: email);
    print('[SecurityMobile] TokenStorage.saveTokens - tokens saved');
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _idTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _cognitoSubjectKey);
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _emailKey);
  }

  Future<bool> isAuthenticated() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
