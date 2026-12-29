import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color darkMahogany = Color(0xFF1E0E05);
  static const Color richBrown = Color(0xFF3B1E0D);
  static const Color bronzeGold = Color(0xFFD97828);
  static const Color warmAmber = Color(0xFFF2A65A);
  static const Color sandCream = Color(0xFFE5CDB5);
  static const Color parchmentLight = Color(0xFFF9F3EC);
  static const Color cardWhite = Color(0xFFFFFCF8);
}

class AppTheme {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.parchmentLight,
      primaryColor: AppColors.richBrown,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.bronzeGold,
        primary: AppColors.richBrown,
        secondary: AppColors.bronzeGold,
        surface: AppColors.parchmentLight,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkMahogany,
        foregroundColor: AppColors.sandCream,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.playfairDisplay(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.warmAmber,
          letterSpacing: 0.5,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bronzeGold,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.sandCream),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.sandCream, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.bronzeGold, width: 2),
        ),
      ),
    );
  }
}