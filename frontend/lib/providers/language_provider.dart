import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const _preferenceKey = 'ayo_language_code';
  String _languageCode = 'id';

  String get languageCode => _languageCode;
  bool get isEnglish => _languageCode == 'en';
  Locale get locale => Locale(_languageCode);
  String get intlLocale => isEnglish ? 'en_US' : 'id_ID';

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedLanguage = preferences.getString(_preferenceKey);
    if (savedLanguage == 'id' || savedLanguage == 'en') {
      _languageCode = savedLanguage!;
      notifyListeners();
    }
  }

  Future<void> toggle() => setLanguage(isEnglish ? 'id' : 'en');

  Future<void> setLanguage(String languageCode) async {
    if (languageCode != 'id' && languageCode != 'en') {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    if (_languageCode == languageCode) return;

    _languageCode = languageCode;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_preferenceKey, languageCode);
  }
}

class LanguageScope extends InheritedNotifier<LanguageProvider> {
  const LanguageScope({
    required LanguageProvider notifier,
    required super.child,
    super.key,
  }) : super(notifier: notifier);

  static LanguageProvider? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LanguageScope>()
        ?.notifier;
  }

  static LanguageProvider of(BuildContext context) {
    final provider = maybeOf(context);
    assert(provider != null, 'LanguageScope not found above this context.');
    return provider!;
  }
}
