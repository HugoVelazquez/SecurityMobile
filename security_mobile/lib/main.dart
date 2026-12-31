import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart' as theme_provider;
import 'router/app_router.dart';

void main() {
  print('[SecurityMobile] main() - App starting...');
  runApp(const ProviderScope(child: SecurityMobileApp()));
  print('[SecurityMobile] main() - runApp called');
}

class SecurityMobileApp extends ConsumerWidget {
  const SecurityMobileApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeState = ref.watch(theme_provider.themeModeProvider);
    final themeMode = themeState.isDark ? ThemeMode.dark : ThemeMode.light;

    return MaterialApp.router(
      title: 'SecurityMobile',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
