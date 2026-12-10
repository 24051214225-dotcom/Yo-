import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  static const sportRed = Color(0xFFD32F2F);
  static const deepRed = Color(0xFFB71C1C);
  static const brightRed = Color(0xFFEF5350);

  static LinearGradient heroGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors: isDark
          ? const [Color(0xFF8F171B), Color(0xFFD32F2F)]
          : const [Color(0xFFB71C1C), Color(0xFFE53935)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF1E2025) : Colors.white;
    final page = isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA);
    final primary = isDark ? brightRed : sportRed;
    final onSurface = isDark ? const Color(0xFFF1F1F1) : const Color(0xFF17191D);
    final muted = isDark ? const Color(0xFFB2B7C0) : const Color(0xFF646B75);
    final outline = isDark ? const Color(0xFF41444B) : const Color(0xFFE1E4E8);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
    ).copyWith(
      primary: primary,
      onPrimary: isDark ? const Color(0xFF2A0000) : Colors.white,
      primaryContainer: isDark
          ? const Color(0xFF5F2428)
          : const Color(0xFFFFE8E7),
      onPrimaryContainer: isDark
          ? const Color(0xFFFFDAD8)
          : const Color(0xFF781D1D),
      secondary: isDark ? const Color(0xFFFFB74D) : const Color(0xFF8A4B08),
      onSecondary: isDark ? const Color(0xFF302000) : Colors.white,
      secondaryContainer: isDark
          ? const Color(0xFF4A3516)
          : const Color(0xFFFFF0D6),
      onSecondaryContainer: isDark
          ? const Color(0xFFFFDFA8)
          : const Color(0xFF523500),
      tertiary: isDark ? const Color(0xFFFFB74D) : const Color(0xFF8A4B08),
      onTertiary: isDark ? const Color(0xFF302000) : Colors.white,
      tertiaryContainer: isDark
          ? const Color(0xFF4A3516)
          : const Color(0xFFFFF0D6),
      onTertiaryContainer: isDark
          ? const Color(0xFFFFDFA8)
          : const Color(0xFF523500),
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: muted,
      outline: outline,
      outlineVariant: outline,
      error: isDark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      errorContainer: isDark
          ? const Color(0xFF5B2523)
          : const Color(0xFFFCE8E6),
      onErrorContainer: isDark
          ? const Color(0xFFFFDAD6)
          : const Color(0xFF7E1B16),
    );
    final baseTextTheme = (isDark
            ? ThemeData.dark().textTheme
            : ThemeData.light().textTheme)
        .apply(
          fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
          bodyColor: onSurface,
          displayColor: onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: page,
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
        ),
        displayMedium: baseTextTheme.displayMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.9,
        ),
        displaySmall: baseTextTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
        ),
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.45,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: page,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: outline),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
