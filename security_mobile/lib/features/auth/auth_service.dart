import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';

import '../../core/storage/token_storage.dart';

class AuthService {
  final Dio _dio;
  final TokenStorage _tokenStorage;
  final String _clientId;
  final String? _clientSecret;
  final String _poolId;
  final String _region;
  final String _domain;
  final String _redirectUri;
  final List<String> _scopes;

  AuthService({
    required Dio dio,
    required TokenStorage tokenStorage,
    required String clientId,
    String? clientSecret,
    required String poolId,
    required String region,
    required String domain,
    required String redirectUri,
    required List<String> scopes,
  }) : _dio = dio,
       _tokenStorage = tokenStorage,
       _clientId = clientId,
       _clientSecret = clientSecret,
       _poolId = poolId,
       _region = region,
       _domain = domain,
       _redirectUri = redirectUri,
       _scopes = scopes;

  String get cognitoDomain => 'https://$_domain';

  /// Generate PKCE code verifier (43-128 characters)
  String generateCodeVerifier() {
    const _chars = 'A-Za-z0-9-._~';
    final random = Random.secure();
    return List.generate(
      128,
      (index) => _chars[random.nextInt(_chars.length)],
    ).join();
  }

  /// Generate PKCE code challenge from verifier (SHA256 + base64url)
  String generateCodeChallenge(String verifier) {
    final bytes = utf8.encode(verifier);
    final digest = sha256.convert(bytes);
    return base64Url
        .encode(digest.bytes)
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll(RegExp(r'=+$'), '');
  }

  /// Get Cognito Hosted UI authorization URL
  Uri getAuthorizationUrl({
    required String codeVerifier,
    required String state,
  }) {
    return Uri.https(
      _domain,
      '/oauth2/authorize',
      {
        'client_id': _clientId,
        'response_type': 'code',
        'scope': _scopes.join(' '),
        'redirect_uri': _redirectUri,
        'state': state,
        'code_challenge_method': 'S256',
        'code_challenge': generateCodeChallenge(codeVerifier),
      },
    );
  }

  /// Exchange authorization code for tokens
  Future<void> exchangeCodeForTokens({
    required String code,
    required String codeVerifier,
  }) async {
    print('[SecurityMobile] exchangeCodeForTokens - exchanging code for tokens');
    print('[SecurityMobile] exchangeCodeForTokens - domain: $_domain, clientId: $_clientId, redirectUri: $_redirectUri, clientSecret: ${_clientSecret != null ? 'set' : 'not set'}');
    final formData = {
      'grant_type': 'authorization_code',
      'client_id': _clientId,
      'code': code,
      'redirect_uri': _redirectUri,
      'code_verifier': codeVerifier,
    };
    if (_clientSecret != null && _clientSecret!.isNotEmpty) {
      formData['client_secret'] = _clientSecret!;
      print('[SecurityMobile] exchangeCodeForTokens - including client_secret');
    }
    final response = await _dio.post(
      '$cognitoDomain/oauth2/token',
      data: formData,
      options: Options(
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
    );

    print('[SecurityMobile] exchangeCodeForTokens - response status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final data = response.data;
      await _tokenStorage.saveTokens(
        accessToken: data['access_token'],
        idToken: data['id_token'],
        refreshToken: data['refresh_token'],
        cognitoSubject: _extractSubjectFromIdToken(data['id_token']),
        username: data['username'] ?? '',
        email: data['email'] ?? '',
      );
      print('[SecurityMobile] exchangeCodeForTokens - tokens saved successfully');
    } else {
      print('[SecurityMobile] exchangeCodeForTokens - FAILED: ${response.statusCode} ${response.data}');
      throw Exception('Token exchange failed: ${response.statusCode} ${response.data}');
    }
  }

  /// Refresh access token using refresh token
  Future<void> refreshAccessToken() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('No refresh token available');
    }

    final response = await _dio.post(
      '$cognitoDomain/oauth2/token',
      data: {
        'grant_type': 'refresh_token',
        'client_id': _clientId,
        'refresh_token': refreshToken,
      },
      options: Options(
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
    );

    if (response.statusCode == 200) {
      final data = response.data;
      await _tokenStorage.saveTokens(
        accessToken: data['access_token'],
        idToken: data['id_token'],
        refreshToken: data['refresh_token'] ?? refreshToken,
        cognitoSubject: await _tokenStorage.getCognitoSubject() ?? '',
        username: await _tokenStorage.getUsername() ?? '',
        email: await _tokenStorage.getEmail() ?? '',
      );
    } else {
      await _tokenStorage.clearTokens();
      throw Exception('Token refresh failed: ${response.statusCode}');
    }
  }

  /// Sign out — clear tokens
  Future<void> signOut() async {
    await _tokenStorage.clearTokens();
  }

  /// Check if user is authenticated (has valid tokens)
  Future<bool> isAuthenticated() async {
    return await _tokenStorage.isAuthenticated();
  }

  /// Get stored access token
  Future<String?> getAccessToken() async {
    return await _tokenStorage.getAccessToken();
  }

  /// Extract cognito:sub from ID token (without verification — for local use only)
  String _extractSubjectFromIdToken(String idToken) {
    try {
      final parts = idToken.split('.');
      if (parts.length != 3) return '';
      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      return map['sub'] ?? '';
    } catch (_) {
      return '';
    }
  }
}
