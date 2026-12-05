import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ayo_sewa_lapangan/config/app_theme.dart';
import 'package:ayo_sewa_lapangan/config/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme preference defaults to light and persists changes', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider();

    expect(await provider.load(), ThemeMode.light);
    await provider.save(ThemeMode.dark);
    expect(await provider.load(), ThemeMode.dark);
    await provider.save(ThemeMode.light);
    expect(await provider.load(), ThemeMode.light);
  });

  test('light and dark themes use red accents and adaptive surfaces', () {
    expect(AppTheme.light.colorScheme.primary, AppTheme.sportRed);
    expect(AppTheme.light.scaffoldBackgroundColor, const Color(0xFFF8F9FA));
    expect(AppTheme.light.cardTheme.color, Colors.white);

    expect(AppTheme.dark.colorScheme.primary, AppTheme.brightRed);
    expect(AppTheme.dark.colorScheme.onPrimary, const Color(0xFF2A0000));
    expect(AppTheme.dark.scaffoldBackgroundColor, const Color(0xFF121212));
    expect(AppTheme.dark.cardTheme.color, const Color(0xFF1E2025));
  });
}
