import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_theme.dart';

enum ThemeMode { light, dark, system }

class ThemeState {
  final ThemeMode mode;
  final bool isDark;

  ThemeState({
    required this.mode,
    required this.isDark,
  });

  ThemeState copyWith({
    ThemeMode? mode,
    bool? isDark,
  }) {
    return ThemeState(
      mode: mode ?? this.mode,
      isDark: isDark ?? this.isDark,
    );
  }
}

class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier() : super(ThemeState(mode: ThemeMode.system, isDark: false));

  void setMode(ThemeMode mode) {
    bool isDark;
    if (mode == ThemeMode.system) {
      // Default to light if we can't detect system
      isDark = false;
    } else {
      isDark = mode == ThemeMode.dark;
    }
    state = state.copyWith(mode: mode, isDark: isDark);
  }

  void toggleTheme() {
    final newMode = state.mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    setMode(newMode);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  return ThemeNotifier();
});

final themeDataProvider = Provider<ThemeData>((ref) {
  final themeState = ref.watch(themeModeProvider);
  return themeState.isDark ? AppTheme.darkTheme : AppTheme.lightTheme;
});
