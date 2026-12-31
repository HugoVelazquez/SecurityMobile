import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

import '../../core/storage/auth_store.dart';
import 'auth_service.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  String? _codeVerifier;
  String? _state;

  @override
  void initState() {
    super.initState();
    print('[SecurityMobile] LoginPage initState - generating PKCE pair');
    _codeVerifier = _generateCodeVerifier();
    _state = _generateState();
    print('[SecurityMobile] LoginPage initState - codeVerifier: $_codeVerifier, state: $_state');
  }

  String _generateCodeVerifier() {
    const _chars = 'A-Za-z0-9-._~';
    final random = Random.secure();
    return List.generate(
      128,
      (index) => _chars[random.nextInt(_chars.length)],
    ).join();
  }

  String _generateState() {
    const _chars = 'A-Za-z0-9';
    final random = Random.secure();
    return List.generate(
      32,
      (index) => _chars[random.nextInt(_chars.length)],
    ).join();
  }

  Future<void> _launchCognitoLogin() async {
    print('[SecurityMobile] _launchCognitoLogin - starting');
    if (_codeVerifier == null || _state == null) {
      print('[SecurityMobile] _launchCognitoLogin - missing codeVerifier or state');
      return;
    }

    final authService = ref.read(authApiServiceProvider);
    final authUrl = authService.getAuthorizationUrl(
      codeVerifier: _codeVerifier!,
      state: _state!,
    );

    print('[SecurityMobile] _launchCognitoLogin - authUrl: $authUrl');
    if (await canLaunchUrl(authUrl)) {
      print('[SecurityMobile] _launchCognitoLogin - launching URL in browser');
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
    } else {
      print('[SecurityMobile] _launchCognitoLogin - cannot launch URL');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open browser for login')),
        );
      }
    }
  }

  Future<void> _handleCallback(String code) async {
    if (_codeVerifier == null) return;

    try {
      final authService = ref.read(authApiServiceProvider);
      await authService.exchangeCodeForTokens(
        code: code,
        codeVerifier: _codeVerifier!,
      );

      final accessToken = await authService.getAccessToken();

      ref.read(authStateProvider.notifier).login(
        accessToken: accessToken ?? '',
        idToken: '',
        refreshToken: '',
        roles: ['Security-Admin'],
        username: 'user',
        email: 'user@example.com',
        cognitoSubject: '',
      );

      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.security,
                  size: 80,
                  color: Color(0xFF3B82F6),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Security Mobile',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to continue',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _launchCognitoLogin,
                    icon: const Icon(
                      Icons.login,
                      color: Color(0xFFFFFFFF),
                    ),
                    label: const Text(
                      'Sign in with Cognito',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
