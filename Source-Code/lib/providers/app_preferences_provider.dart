import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const appThemeModePreferenceKey = 'skill_map_theme_mode';
const appReduceMotionPreferenceKey = 'skill_map_reduce_motion';

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final appPreferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferences>(
  AppPreferencesNotifier.new,
);

class AppPreferences {
  const AppPreferences({
    required this.themeMode,
    required this.reduceMotion,
  });

  final ThemeMode themeMode;
  final bool reduceMotion;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    bool? reduceMotion,
  }) {
    return AppPreferences(
      themeMode: themeMode ?? this.themeMode,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }
}

class AppPreferencesNotifier extends Notifier<AppPreferences> {
  @override
  AppPreferences build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    final storedThemeMode =
        preferences?.getString(appThemeModePreferenceKey);
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == storedThemeMode,
      orElse: () => ThemeMode.system,
    );

    return AppPreferences(
      themeMode: themeMode,
      reduceMotion:
          preferences?.getBool(appReduceMotionPreferenceKey) ?? false,
    );
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    final preferences = _requirePreferences();
    final saved = await preferences.setString(
      appThemeModePreferenceKey,
      themeMode.name,
    );
    if (!saved) {
      throw StateError('Could not save the theme preference.');
    }
    state = state.copyWith(themeMode: themeMode);
  }

  Future<void> setReduceMotion(bool reduceMotion) async {
    final preferences = _requirePreferences();
    final saved = await preferences.setBool(
      appReduceMotionPreferenceKey,
      reduceMotion,
    );
    if (!saved) {
      throw StateError('Could not save the motion preference.');
    }
    state = state.copyWith(reduceMotion: reduceMotion);
  }

  SharedPreferences _requirePreferences() {
    final preferences = ref.read(sharedPreferencesProvider);
    if (preferences == null) {
      throw StateError('App preferences are not initialized.');
    }
    return preferences;
  }
}
