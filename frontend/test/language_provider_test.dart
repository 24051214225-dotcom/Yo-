import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ayo_sewa_lapangan/config/app_theme.dart';
import 'package:ayo_sewa_lapangan/providers/language_provider.dart';
import 'package:ayo_sewa_lapangan/screens/login_screen.dart';
import 'package:ayo_sewa_lapangan/utils/app_strings.dart';
import 'package:ayo_sewa_lapangan/widgets/language_toggle_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'language defaults to Indonesian and persists the selected language',
    () async {
      SharedPreferences.setMockInitialValues({});
      final provider = LanguageProvider();

      await provider.load();
      expect(provider.languageCode, 'id');

      await provider.toggle();
      expect(provider.languageCode, 'en');

      final restoredProvider = LanguageProvider();
      await restoredProvider.load();
      expect(restoredProvider.languageCode, 'en');

      await restoredProvider.toggle();
      expect(restoredProvider.languageCode, 'id');
    },
  );

  testWidgets('language toggle immediately updates translated UI', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = LanguageProvider();
    await provider.load();

    await tester.pumpWidget(
      LanguageScope(
        notifier: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const LanguageToggleButton(),
                Builder(
                  builder: (context) =>
                      Text(tr(context, 'Cari lapangan', 'Search fields')),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Cari lapangan'), findsOneWidget);
    await tester.tap(find.text('ID'));
    await tester.pumpAndSettle();

    expect(find.text('Search fields'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Language switched to English'), findsOneWidget);
  });

  testWidgets('login language button updates the full login form', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = LanguageProvider();
    await provider.load();

    await tester.pumpWidget(
      LanguageScope(
        notifier: provider,
        child: MaterialApp(
          home: LoginScreen(onAuthenticated: (_) {}, onToggleTheme: () {}),
        ),
      ),
    );

    expect(find.text('Main seru, jadwal pasti.'), findsOneWidget);
    await tester.tap(find.text('ID'));
    await tester.pumpAndSettle();

    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Play great, lock your schedule.'), findsOneWidget);
    expect(
      find.text(
        'Sign in to find and book your favorite futsal, mini soccer, or padel courts.',
      ),
      findsOneWidget,
    );
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Enter your account email and password.'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text("Don't have an account?"), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Use demo account'), findsNothing);
    expect(find.text('Isi akun demo'), findsNothing);
    expect(find.text('test@ayo-booking.local'), findsNothing);
    expect(find.text('AyoDemo#2026'), findsNothing);
    expect(
      find.text('Ayo[Booking] · court booking made easier'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('login theme button switches between light and dark modes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = LanguageProvider();
    await provider.load();
    var isDark = false;

    await tester.pumpWidget(
      LanguageScope(
        notifier: provider,
        child: StatefulBuilder(
          builder: (context, setState) => MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: LoginScreen(
              onAuthenticated: (_) {},
              onToggleTheme: () => setState(() => isDark = !isDark),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      const Color(0xFFFFF8F8),
    );
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      const Color(0xFF121010),
    );
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
  });
}
