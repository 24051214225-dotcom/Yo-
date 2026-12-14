import 'package:flutter/widgets.dart';

import '../providers/language_provider.dart';

String tr(BuildContext context, String idText, String enText) {
  return LanguageScope.maybeOf(context)?.isEnglish == true ? enText : idText;
}

String appIntlLocale(BuildContext context) =>
    LanguageScope.maybeOf(context)?.intlLocale ?? 'id_ID';
