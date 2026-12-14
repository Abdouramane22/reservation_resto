import 'package:flutter/material.dart';

/// Couleurs du design system ABINCI (maquettes Stitch).
abstract final class AppColors {
  static const primary = Color(0xFF1A4B8C); // bleu institutionnel EMIG
  static const navy = Color(0xFF102B50);
  static const accent = Color(0xFFC6283D); // rouge institutionnel
  static const accentLight = Color(0xFFFCEBED);
  static const lightBlue = Color(0xFFEAF1FA);
  static const ivory = Color(0xFFFCF9F4);
  static const border = Color(0xFFD0D7E2);
  static const text = Color(0xFF252B35);
  static const muted = Color(0xFF737B87);
}

/// Thème de l'application (repris à l'identique de la version d'Abdouramane).
ThemeData buildAppTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      surface: AppColors.ivory,
      error: AppColors.accent,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.ivory,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.ivory,
      foregroundColor: AppColors.text,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    useMaterial3: true,
  );
}
