import 'package:flutter/material.dart';

/// Palet warna ChiliGuard — dark forest + lime accent + glass.
/// Nama konstanta lama dipertahankan agar seluruh kode lain tetap kompatibel.
class AppColors {
  static const primary = Color(0xFFC6F135); // lime accent
  static const primaryDark = Color(0xFF1F6B3F);
  static const primaryDeep = Color(0xFF06130D);
  static const mint = Color(0xFF173528);
  static const chili = Color(0xFFFF6B5E);
  static const amber = Color(0xFFFFC857);
  static const blue = Color(0xFF7CC4FF);
  static const bg = Color(0xFF08170F);
  static const surface = Color(0xFF12271D);
  static const text = Color(0xFFF3F8F1);
  static const muted = Color(0xFF9FB3A6);
  static const border = Color(0x24FFFFFF);
  static const lime = Color(0xFFE4FF8C);

  // Baru
  static const forest = Color(0xFF2F7D4F);
  static const sage = Color(0xFF7F9188);
  static const onAccent = Color(0xFF0B1F12); // teks di atas tombol lime

  static Color forStatus(String status) {
    switch (status) {
      case 'healthy':
        return primary;
      case 'warning':
        return amber;
      case 'critical':
        return chili;
      default:
        return muted;
    }
  }

  static Color forSeverity(String severity) {
    switch (severity) {
      case 'none':
        return primary;
      case 'low':
        return blue;
      case 'medium':
        return amber;
      case 'high':
        return chili;
      default:
        return muted;
    }
  }
}

/// Gaya teks: judul besar tipis (ala referensi), label kecil kapital.
class AppText {
  static const display = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w300,
    height: 1.06,
    letterSpacing: -1.4,
    color: AppColors.text,
  );
  static const h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w300,
    letterSpacing: -.6,
    color: AppColors.text,
  );
  static const h2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    letterSpacing: -.3,
    color: AppColors.text,
  );
  static const title = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -.1,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 12.5,
    height: 1.5,
    color: AppColors.muted,
  );
  static const label = TextStyle(
    fontSize: 10,
    letterSpacing: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.muted,
  );
}

class AppTheme {
  /// Nama `light` dipertahankan supaya main.dart lama tetap valid,
  /// walau tema sekarang bergaya gelap-kaca.
  static ThemeData get light {
    const scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onAccent,
      secondary: AppColors.forest,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.chili,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: 'Roboto',
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF14291F),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.border),
        ),
        titleTextStyle: AppText.h2,
        contentTextStyle: AppText.body,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1B3A2B),
        contentTextStyle: const TextStyle(color: AppColors.text, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onAccent,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: .07),
        hintStyle: const TextStyle(color: AppColors.muted),
        labelStyle: const TextStyle(color: AppColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
        ),
      ),
    );
  }

  /// Dekorasi kartu "kaca" tanpa blur (untuk Container biasa).
  /// Untuk efek blur sungguhan gunakan widget `GlassCard`.
  static BoxDecoration card({Color? color, double radius = 22}) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (color ?? Colors.white).withValues(alpha: .12),
            (color ?? Colors.white).withValues(alpha: .05),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .13)),
      );
}
