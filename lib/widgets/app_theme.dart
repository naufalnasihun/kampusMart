import 'package:flutter/material.dart';
import '../core/theme_controller.dart';

// Nongkrongin Univ — Sistem Desain Biru (dukung mode terang & gelap)
class AppTheme {
  static const primary = Color(0xFF1D4ED8); // biru profesional
  static const primaryDark = Color(0xFF1E40AF);
  static const primaryLight = Color(0xFF3B82F6);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFDC2626);

  // legacy alias agar file lama tidak error
  static const emerald = primary;
  static const emeraldLight = primaryLight;
  static const emeraldDark = primaryDark;

  /// Mode gelap sedang aktif? Dibaca dari [ThemeController].
  static bool get isDark => ThemeController.instance.value;

  // ---- Palet adaptif (berubah mengikuti mode aktif) ----
  static Color get bg => isDark ? const Color(0xFF0B1220) : const Color(0xFFF8FAFC);
  static Color get surface => isDark ? const Color(0xFF111827) : Colors.white;
  static Color get line => isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0);
  static Color get ink => isDark ? const Color(0xFFE5E7EB) : const Color(0xFF0F172A);
  static Color get muted => isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get primarySoft => isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF);
  static Color get cream => isDark ? const Color(0xFF1F2937) : const Color(0xFFFFFBEB);
  static Color get cream2 => isDark ? const Color(0xFF374151) : const Color(0xFFFEF3C7);

  static ThemeData light() => _build(
        brightness: Brightness.light,
        bg: const Color(0xFFF8FAFC),
        surface: Colors.white,
        line: const Color(0xFFE2E8F0),
        ink: const Color(0xFF0F172A),
        muted: const Color(0xFF64748B),
        primary: primary,
        primarySoft: const Color(0xFFEFF6FF),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        bg: const Color(0xFF0B1220),
        surface: const Color(0xFF111827),
        line: const Color(0xFF1F2937),
        ink: const Color(0xFFE5E7EB),
        muted: const Color(0xFF94A3B8),
        primary: primaryLight,
        primarySoft: const Color(0xFF1E293B),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color line,
    required Color ink,
    required Color muted,
    required Color primary,
    required Color primarySoft,
  }) {
    const radius = 14.0;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppTheme.primary,
      primary: primary,
      secondary: primaryLight,
      surface: surface,
      error: error,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Inter',
      textTheme: TextTheme(
        titleLarge: TextStyle(fontWeight: FontWeight.w800, color: ink, letterSpacing: -0.35, fontSize: 20),
        titleMedium: TextStyle(fontWeight: FontWeight.w700, color: ink, fontSize: 16),
        bodyMedium: TextStyle(color: ink, height: 1.55, fontSize: 13.5),
        bodySmall: TextStyle(color: muted, height: 1.45, fontSize: 12.5),
        labelLarge: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.1, fontSize: 13),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: surface,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 16, letterSpacing: -0.2),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: const Color(0x1A0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: line, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TextStyle(color: muted, fontSize: 13.5, fontWeight: FontWeight.w400),
        labelStyle: TextStyle(color: muted, fontSize: 13.5, fontWeight: FontWeight.w500),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: error)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: error, width: 1.4)),
        prefixIconColor: muted,
        suffixIconColor: muted,
        constraints: const BoxConstraints(minHeight: 48),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: 0.1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: ink),
        selectedColor: primarySoft,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        selectedIconTheme: IconThemeData(color: primary),
        selectedLabelTextStyle: TextStyle(color: primary, fontWeight: FontWeight.w700, fontSize: 13),
        unselectedIconTheme: IconThemeData(color: muted),
        unselectedLabelTextStyle: TextStyle(color: muted, fontSize: 13),
      ),
    );
  }
}
