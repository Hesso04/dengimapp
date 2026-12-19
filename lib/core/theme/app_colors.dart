import 'package:flutter/material.dart';

/// DENGİM Renk Paleti — Sakin, göz yormayan monokrom (siyah / beyaz / gri) tasarım
class AppColors {
  AppColors._();

  // ─── Ana Renkler ──────────────────────────────────────────────────
  static const Color scaffold = Color(0xFFF7F7F8);       // Sakin açık gri-beyaz arka plan
  static const Color scaffoldDark = Color(0xFF0A0A0B);   // Yumuşak koyu arka plan
  static const Color primary = Color(0xFF52525B);        // Nötr koyu gri (açık & koyu zeminde okunur, beyaz metinle 7.6:1)
  static const Color primaryLight = Color(0xFF52525B);   // Orta gri vurgu
  static const Color secondary = Color(0xFF71717A);      // Kaliteli gri

  // ─── Nötr & Durum Renkleri (gerekmedikçe renk dışına çıkılmaz) ───
  static const Color blue = Color(0xFF52525B);
  static const Color green = Color(0xFF16A34A);
  static const Color red = Color(0xFFDC2626);
  static const Color orange = Color(0xFFD97706);
  static const Color vibrantGold = Color(0xFF71717A);

  static const Color black = Color(0xFF111113);
  static const Color white = Color(0xFFFFFFFF);

  // ─── Sakin Monokrom Gradientler ──────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF27272A), Color(0xFF111113)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFF3F3F46), Color(0xFF18181B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Metin Renkleri ───────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF111113);
  static const Color textSecondary = Color(0xFF52525B);  // Erişilebilir koyu gri (açık zeminde 7.5:1)
  static const Color textTertiary = Color(0xFF71717A);
  static const Color textPrimaryDark = Color(0xFFFAFAFA);
  static const Color textSecondaryDark = Color(0xFFA1A1AA); // Erişilebilir açık gri (koyu zeminde 7.4:1)

  // ─── Yüzey Renkleri ───────────────────────────────────────────────
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFF1F1F3);   // Input, chip, ikon dolgusu
  static const Color surfaceDark = Color(0xFF1C1C1F);    // Dark mode input/chip dolgusu
  static const Color cardDark = Color(0xFF141416);       // Dark mode kart arka planı
  static const Color borderLight = Color(0xFFE4E4E7);
  static const Color borderDark = Color(0xFF27272A);

  // ─── Durum Renkleri ───────────────────────────────────────────────
  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);

  // ─── Tasarım Tokenları ────────────────────────────────────────────
  static const double neoRadius = 14.0;
  static const double neoRadiusSmall = 10.0;
  static const double neoRadiusLarge = 20.0;
  static const double neoRadiusXL = 28.0;

  // Border genişlikleri (minimalist)
  static const double neoBorderWidth = 1.0;
  static const double neoBorderWidthPixels = 1.0;
  static const double neoBorderWidthSmall = 0.5;
  static const double neoBorderWidthSmallPixels = 0.5;
  static const double neoBorderWidthLarge = 1.5;
  static const double neoBorderWidthLargePixels = 1.5;

  // ─── Yumuşak Gölgeler ─────────────────────────────────────────────
  static BoxShadow get neoShadow => BoxShadow(
    color: Colors.black.withValues(alpha: 0.05),
    offset: const Offset(0, 4),
    blurRadius: 16,
    spreadRadius: 0,
  );

  static BoxShadow get neoShadowLarge => BoxShadow(
    color: Colors.black.withValues(alpha: 0.08),
    offset: const Offset(0, 6),
    blurRadius: 20,
    spreadRadius: 0,
  );

  static BoxShadow get neoShadowSmall => BoxShadow(
    color: Colors.black.withValues(alpha: 0.04),
    offset: const Offset(0, 2),
    blurRadius: 8,
    spreadRadius: 0,
  );

  static BoxShadow get primaryShadow => BoxShadow(
    color: Colors.black.withValues(alpha: 0.14),
    offset: const Offset(0, 4),
    blurRadius: 12,
    spreadRadius: 0,
  );
}
