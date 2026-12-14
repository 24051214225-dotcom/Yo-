import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ayo_sewa_lapangan/providers/language_provider.dart';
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
}
