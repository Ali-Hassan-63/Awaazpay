import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class AppTheme {
  /// Tests set this to false to avoid network font fetching.
  static bool useGoogleFonts = true;

  static ThemeData light({String lang = 'en', bool highContrast = false}) {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
    final primary = highContrast ? Colors.black : AppColors.navy;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: primary,
      secondary: highContrast ? const Color(0xFF00695C) : AppColors.teal,
      surface: Colors.white,
      error: AppColors.error,
      brightness: Brightness.light,
    );
    var tt = base.textTheme;
    if (useGoogleFonts) {
      try {
        tt = lang == 'ur' ? GoogleFonts.notoNaskhArabicTextTheme(tt) : GoogleFonts.poppinsTextTheme(tt);
      } catch (_) {}
    }
    tt = tt.apply(bodyColor: primary, displayColor: primary);
    final borderColor = highContrast ? Colors.black : AppColors.border;
    OutlineInputBorder border(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));

    return base.copyWith(
      colorScheme: scheme,
      textTheme: tt,
      scaffoldBackgroundColor: highContrast ? Colors.white : AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: highContrast ? Colors.white : AppColors.background,
        foregroundColor: primary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: tt.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: primary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: primary,
          side: BorderSide(color: highContrast ? Colors.black : AppColors.navy, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: highContrast ? Colors.black : AppColors.teal)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(borderColor, highContrast ? 1.6 : 1),
        enabledBorder: border(borderColor, highContrast ? 1.6 : 1),
        focusedBorder: border(highContrast ? Colors.black : AppColors.teal, 2),
        errorBorder: border(AppColors.error),
        focusedErrorBorder: border(AppColors.error, 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: (highContrast ? Colors.black : AppColors.teal).withOpacity(0.15),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primary)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
