import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ثيم التصميم الجديد (أزرق فانتزيا + برتقالي، خلفية فاتحة).
/// ملحوظة: أسماء الثوابت القديمة (darkBg, cardBg, ...) محفوظة عشان باقي الشاشات تشتغل.
class AppTheme {
  // --- COLORS ---
  static const Color darkBg = Color(0xFFF5F6FB); // خلفية الصفحات
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color primaryColor = Color(0xFF243187); // الأزرق
  static const Color primaryDark = Color(0xFF1A2468);
  static const Color primarySoft = Color(0xFFECEEFA);
  static const Color heroAlt = Color(0xFF2F3C96);
  static const Color accent = Color(0xFFF04E12); // البرتقالي (زرار الحجز السريع)
  static const Color accentBrand = Color(0xFFFE5B1E);
  static const Color accentSoft = Color(0xFFFFEEE6);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF5A5F7A);
  static const Color hint = Color(0xFF7C8199);
  static const Color dividerColor = Color(0xFFE3E5F0);
  static const Color fieldBorder = Color(0xFFDCDFEB);
  static const Color fieldBg = Color(0xFFFAFAFD);
  static const Color errorColor = Color(0xFFB42318);
  static const Color errorSoft = Color(0xFFFFF1F0);
  static const Color success = Color(0xFF12805C);
  static const Color accentColor = accent;

  static String? get fontFamily => GoogleFonts.ibmPlexSansArabic().fontFamily;

  // --- GRADIENTS (الاسم القديم محفوظ) ---
  static const LinearGradient greenGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF243187), Color(0xFF2F3C96)],
  );

  // --- SHADOWS ---
  static List<BoxShadow> get greenGlow => [
        BoxShadow(
          color: primaryColor.withOpacity(0.25),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];

  // --- INPUT DECORATION ---
  static InputDecoration inputDecoration(String hintText, IconData icon) {
    OutlineInputBorder b(Color c, [double w = 1.5]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: hint, fontSize: 15),
      prefixIcon: Icon(icon, color: primaryColor, size: 20),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      border: b(fieldBorder),
      enabledBorder: b(fieldBorder),
      focusedBorder: b(primaryColor),
      filled: true,
      fillColor: fieldBg,
    );
  }

  // --- THEME DATA ---
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: darkBg,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: accent,
        error: errorColor,
        surface: cardBg,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: cardBg,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
