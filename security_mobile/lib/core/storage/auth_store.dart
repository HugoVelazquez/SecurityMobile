import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../features/auth/auth_service.dart';
import 'token_storage.dart';

class AuthState {
  final bool isAuthenticated;
  final String? accessToken;
  final String? idToken;
  final String? refreshToken;
  final List<String> roles;
  final String? username;
  final String? email;
  final String? cognitoSubject;

  const AuthState({
    this.isAuthenticated = false,
    this.accessToken,
    this.idToken,
    this.refreshToken,
    this.roles = const [],
    this.username,
    this.email,
    this.cognitoSubject,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    String? accessToken,
    String? idToken,
    String? refreshToken,
    List<String>? roles,
    String? username,
    String? email,
    String? cognitoSubject,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      accessToken: accessToken ?? this.accessToken,
      idToken: idToken ?? this.idToken,
      refreshToken: refreshToken ?? this.refreshToken,
      roles: roles ?? this.roles,
      username: username ?? this.username,
      email: email ?? this.email,
      cognitoSubject: cognitoSubject ?? this.cognitoSubject,
    );
  }

  AuthState get unauthenticated => const AuthState(isAuthenticated: false);
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState(isAuthenticated: false));

  void login({
    required String accessToken,
    required String idToken,
    required String refreshToken,
    required List<String> roles,
    required String username,
    required String email,
    required String cognitoSubject,
  }) {
    print('[SecurityMobile] AuthNotifier.login - authenticated: true, username: $username, roles: $roles');
    state = state.copyWith(
      isAuthenticated: true,
      accessToken: accessToken,
      idToken: idToken,
      refreshToken: refreshToken,
      roles: roles,
      username: username,
      email: email,
      cognitoSubject: cognitoSubject,
    );
  }

  void logout() {
    state = const AuthState(isAuthenticated: false);
  }

  void updateRoles(List<String> roles) {
    state = state.copyWith(roles: roles);
  }

  bool hasRole(String role) {
    return state.roles.contains(role);
  }

  bool hasAnyRole(List<String> roles) {
    return roles.any((r) => state.roles.contains(r));
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

final authServiceProvider = Provider((ref) => ref.read(authStateProvider.notifier));

final authApiServiceProvider = Provider((ref) {
  return AuthService(
    dio: Dio(),
    tokenStorage: TokenStorage(FlutterSecureStorage()),
    clientId: '7dl7fchmj8hfq7hqednu2a81ss',
    clientSecret: '4diufordcl4eagce2dek1963bblmaapj2dk50a4a1ktu2dp6352',  // Uncomment and set if your Cognito App Client is confidential
    poolId: 'us-east-1_XmrO44CA8',
    region: 'us-east-1',
    domain: 'us-east-1xmro44ca8.auth.us-east-1.amazoncognito.com',
    redirectUri: 'com.company.securitymobile://callback',
    scopes: ['email', 'openid', 'phone'],
  );
});
