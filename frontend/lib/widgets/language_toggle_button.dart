import 'package:flutter/material.dart';

import '../providers/language_provider.dart';
import '../utils/app_strings.dart';

class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = LanguageScope.of(context);
    return Tooltip(
      message: tr(context, 'Ganti bahasa', 'Switch language'),
      child: TextButton.icon(
        onPressed: () async {
          await provider.toggle();
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tr(
                  context,
                  'Bahasa diubah ke Indonesia',
                  'Language switched to English',
                ),
              ),
            ),
          );
        },
        icon: const Icon(Icons.language_rounded),
        label: Text(provider.languageCode.toUpperCase()),
      ),
    );
  }
}
