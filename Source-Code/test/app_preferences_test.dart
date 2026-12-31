import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/providers/app_preferences_provider.dart';

void main() {
  test('loads and saves theme and motion preferences', () async {
    SharedPreferences.setMockInitialValues({
      appThemeModePreferenceKey: 'dark',
      appReduceMotionPreferenceKey: true,
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    final initial = container.read(appPreferencesProvider);
    expect(initial.themeMode, ThemeMode.dark);
    expect(initial.reduceMotion, isTrue);

    await container
        .read(appPreferencesProvider.notifier)
        .setThemeMode(ThemeMode.light);
    await container
        .read(appPreferencesProvider.notifier)
        .setReduceMotion(false);

    expect(preferences.getString(appThemeModePreferenceKey), 'light');
    expect(preferences.getBool(appReduceMotionPreferenceKey), isFalse);
    expect(container.read(appPreferencesProvider).themeMode, ThemeMode.light);
    expect(container.read(appPreferencesProvider).reduceMotion, isFalse);
  });
}
