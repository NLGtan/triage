// lib/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ─── Palette ────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey100 = Color(0xFFF5F5F5); // Card bg / subtle fill
  static const Color grey200 = Color(0xFFE5E5E5); // Dividers
  static const Color grey400 = Color(0xFFA3A3A3); // Secondary text
  static const Color grey500 = Color(0xFF737373); // Muted text
  static const Color grey600 = Color(0xFF525252); // Body text

  // Status — only place color appears
  static const Color statusGreen = Color(0xFF22C55E);
  static const Color statusRed = Color(0xFFEF4444);
  static const Color statusAmber = Color(0xFFF59E0B);

  // ─── Radius ─────────────────────────────────────────────────
  static const double radiusCard = 20.0;
  static const double radiusButton = 50.0; // Pill shape
  static const double radiusBadge = 8.0;
  static const double radiusInput = 16.0;

  // ─── Typography ─────────────────────────────────────────────
  static TextTheme _buildTextTheme() {
    final heading = GoogleFonts.sora(color: black);
    final body = GoogleFonts.sora(color: grey600);

    return TextTheme(
      // Big headers — bold, tight
      displayLarge: heading.copyWith(
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.0,
          height: 1.1),
      displayMedium: heading.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          height: 1.1),
      displaySmall: heading.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.2),

      headlineLarge: heading.copyWith(
          fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.3),
      headlineMedium:
          heading.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
      headlineSmall:
          heading.copyWith(fontSize: 16, fontWeight: FontWeight.w600),

      titleLarge: heading.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
      titleMedium: heading.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      titleSmall: heading.copyWith(fontSize: 14, fontWeight: FontWeight.w500),

      bodyLarge:
          body.copyWith(fontSize: 16, fontWeight: FontWeight.w400, height: 1.6),
      bodyMedium:
          body.copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5),
      bodySmall: body.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: grey500),

      labelLarge: heading.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      labelMedium: heading.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: grey400),
      labelSmall: heading.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: grey400),
    );
  }

  // ─── Theme ──────────────────────────────────────────────────
  static ThemeData get lightTheme {
    final textTheme = _buildTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: white,
      colorScheme: const ColorScheme.light(
        primary: black,
        onPrimary: white,
        secondary: grey500,
        onSecondary: white,
        surface: white,
        onSurface: black,
        error: statusRed,
        onError: white,
      ),
      textTheme: textTheme,

      // AppBar — invisible, flat
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.headlineMedium,
        iconTheme: const IconThemeData(color: black, size: 22),
      ),

      // Cards — flat white, no border, no shadow
      cardTheme: CardTheme(
        color: grey100,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),

      // Dialogs — flat
      dialogTheme: DialogTheme(
        backgroundColor: white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusCard)),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),

      // SnackBar — black pill
      snackBarTheme: SnackBarThemeData(
        backgroundColor: black,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: white),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton)),
      ),

      // Chips — flat grey pill
      chipTheme: ChipThemeData(
        backgroundColor: grey100,
        side: BorderSide.none,
        elevation: 0,
        labelStyle: textTheme.bodySmall
            ?.copyWith(color: black, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // Input — flat grey fill, no border
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: grey100,
        hintStyle: textTheme.bodyMedium?.copyWith(color: grey400),
        contentPadding: const EdgeInsets.all(20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: BorderSide.none,
        ),
      ),

      // Elevated Button — solid black pill
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: black,
          foregroundColor: white,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusButton)),
          textStyle: textTheme.labelLarge?.copyWith(color: white),
        ),
      ),

      // Text Button — flat
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: grey500,
          textStyle: textTheme.labelLarge,
        ),
      ),

      // Divider — invisible
      dividerTheme: const DividerThemeData(
        color: Colors.transparent,
        thickness: 0,
        space: 0,
      ),
    );
  }
}
