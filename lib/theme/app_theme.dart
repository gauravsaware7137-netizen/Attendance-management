import 'package:flutter/material.dart';
import '../widgets/professional_slide_view.dart';

class AppTheme {
  // Calm, Minimalist Executive Palette
  static const Color primary = Color(0xFF2563EB);        // Clean Blue Accent
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFFEFF6FF);   // Subtle Blue Tint
  static const Color primaryBlue = primary;

  static const Color background = Color(0xFFF8FAFC);     // Soft neutral canvas
  static const Color surfaceWhite = Colors.white;

  // Calm Status Tones (Soft pastels that do not clash or shout)
  static const Color success = Color(0xFF16A34A);        // Green
  static const Color successBg = Color(0xFFF0FDF4);
  static const Color successText = Color(0xFF15803D);

  static const Color warning = Color(0xFFD97706);        // Amber
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningText = Color(0xFFB45309);

  static const Color danger = Color(0xFFDC2626);         // Red
  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color dangerText = Color(0xFFB91C1C);

  static const Color info = Color(0xFF7C3AED);           // Purple
  static const Color infoBg = Color(0xFFF5F3FF);
  static const Color infoText = Color(0xFF6D28D9);

  static const Color cyan = Color(0xFF0891B2);           // Cyan
  static const Color cyanBg = Color(0xFFECFEFF);
  static const Color cyanText = Color(0xFF0E7490);

  // Typography & Neutral Borders
  static const Color textDark = Color(0xFF0F172A);       // Slate 900
  static const Color textSecondary = Color(0xFF334155);  // Slate 700
  static const Color textMuted = Color(0xFF64748B);      // Slate 500
  static const Color textLight = Color(0xFF94A3B8);      // Slate 400
  static const Color borderSubtle = Color(0xFFE2E8F0);   // Slate 200

  // Very subtle, calm shadow (No loud glowing shadows)
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SilentSlidePageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: SilentSlidePageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: SilentSlidePageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      surface: surfaceWhite,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: textDark,
      centerTitle: false,
      titleSpacing: 4,
      titleTextStyle: TextStyle(
        color: textDark,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: textDark, size: 22),
      shape: Border(
        bottom: BorderSide(
          color: Color(0xFFE2E8F0),
          width: 1.0,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: borderSubtle, width: 1.0),
      ),
      color: Colors.white,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      hintStyle: const TextStyle(color: textLight, fontSize: 13),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
      ),
    ),
  );
}
