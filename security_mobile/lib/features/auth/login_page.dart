import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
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

    print('[SecurityMobile] _launchCognitoLogin - opening WebView for auth URL: $authUrl');

    if (!mounted) return;

    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => CognitoWebView(authUrl: authUrl),
      ),
    );

    print('[SecurityMobile] _launchCognitoLogin - WebView returned code: $code');

    if (code != null && code.isNotEmpty) {
      await _handleCallback(code);
    } else {
      print('[SecurityMobile] _launchCognitoLogin - no code returned from WebView');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login cancelled')),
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
        context.go('/dashboard');
      }
    } catch (e) {
      print('[SecurityMobile] _handleCallback - LOGIN FAILED: $e');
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

/// In-app WebView for Cognito OAuth authentication.
/// Loads the authorization URL and intercepts the redirect callback
/// to extract the authorization code without leaving the app.
class CognitoWebView extends StatefulWidget {
  final Uri authUrl;

  const CognitoWebView({super.key, required this.authUrl});

  @override
  State<CognitoWebView> createState() => _CognitoWebViewState();
}

class _CognitoWebViewState extends State<CognitoWebView> {
  late WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    print('[SecurityMobile] CognitoWebView initState - loading auth URL');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            print('[SecurityMobile] CognitoWebView loading: $progress%');
          },
          onPageStarted: (String url) {
            print('[SecurityMobile] CognitoWebView page started: $url');
            _checkCallbackUrl(url);
          },
          onPageFinished: (String url) {
            print('[SecurityMobile] CognitoWebView page finished: $url');
            setState(() => _isLoading = false);
            _checkCallbackUrl(url);
          },
          onWebResourceError: (WebResourceError error) {
            print('[SecurityMobile] CognitoWebView error: ${error.description}');
          },
          onNavigationRequest: (NavigationRequest request) {
            print('[SecurityMobile] CognitoWebView navigation: ${request.url}');
            if (_isCallbackUrl(request.url)) {
              print('[SecurityMobile] CognitoWebView - callback URL detected, navigating back');
              return NavigationDecision.prevent;
            }
            if (request.url.contains('/error?')) {
              print('[SecurityMobile] CognitoWebView - error page detected');
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(widget.authUrl);
  }

  /// Check if the URL is the Cognito OAuth callback redirect
  bool _isCallbackUrl(String url) {
    return url.startsWith('com.company.securitymobile://callback') ||
        url.startsWith('https://com.company.securitymobile/callback') ||
        url.contains('com.company.securitymobile://callback?code=');
  }

  /// Extract the authorization code from the callback URL
  void _checkCallbackUrl(String url) {
    if (!_isCallbackUrl(url)) return;

    final uri = Uri.tryParse(url);
    if (uri == null) {
      print('[SecurityMobile] CognitoWebView - failed to parse callback URL');
      return;
    }

    final code = uri.queryParameters['code'];
    final error = uri.queryParameters['error'];
    final errorDescription = uri.queryParameters['error_description'];

    if (error != null) {
      print('[SecurityMobile] CognitoWebView - OAuth error: $error - $errorDescription');
      if (mounted) {
        Navigator.of(context).pop<String?>(null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login error: $errorDescription ?? $error')),
        );
      }
      return;
    }

    if (code != null && code.isNotEmpty) {
      print('[SecurityMobile] CognitoWebView - authorization code received');
      if (mounted) {
        Navigator.of(context).pop<String>(code);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign in with Cognito'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop<String?>(null),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
