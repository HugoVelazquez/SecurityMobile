import 'package:go_router/go_router.dart';

class DeepLinkService {
  static void handleDeepLink(Uri uri, GoRouter router) {
    if (uri.path == '/callback') {
      final code = uri.queryParameters['code'];
      final state = uri.queryParameters['state'];
      final error = uri.queryParameters['error'];

      if (error != null) {
        // Handle Cognito error
        debugPrint('Cognito error: $error');
        return;
      }

      if (code != null) {
        // Exchange code for tokens via auth service
        debugPrint('Authorization code received: $code');
        // router.push('/login/callback?code=$code');
      }
    }
  }
}
