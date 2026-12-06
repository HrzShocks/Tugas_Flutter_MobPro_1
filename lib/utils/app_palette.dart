import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppPalette {
  static bool get isDark => AppColors.background.computeLuminance() < 0.5;

  // Warna Dasar Netral (Material 3 Flat Clean - Light & Dark Mode)
  static Color get canvasBg =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  // Permukaan Kartu Solid Bersih
  static Color get cardSurface =>
      isDark ? const Color(0xFF1E293B) : Colors.white;

  static Color get cardSurfaceAlt =>
      isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

  // Palet Aksen Solid (Royal Blue + Semantik Material 3)
  static const Color royalBlue = Color(0xFF2563EB);
  static const Color oceanDeep = Color(0xFF1D4ED8);
  static const Color oceanBright = royalBlue;
  static const Color indigo = royalBlue;
  static const Color violet = Color(0xFF4F46E5);
  static const Color electricBlue = royalBlue;
  static const Color cyan = Color(0xFF0284C7);
  static const Color emerald = Color(0xFF059669);
  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFE11D48);
  static const Color pink = Color(0xFFDB2777);

  // Warna Solid Rata (Dipertahankan bertipe LinearGradient agar kompatibel tanpa gradasi visual)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [royalBlue, royalBlue],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [royalBlue, royalBlue],
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [cyan, cyan],
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [emerald, emerald],
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [amber, amber],
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [rose, rose],
  );

  // Border Halus & Elevasi Ringan Flat
  static Color get subtleBorder =>
      isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.22)
              : const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];

  /// Dihapus efek neon/glow untuk tampilan Material 3 Flat Solid
  static List<BoxShadow> glowShadow(Color color) => const [];

  /// Latar Belakang Netral Flat Solid (0% Gradien / 0% Aurora)
  static Widget buildAuroraBackground({required Widget child}) {
    return Container(
      color: canvasBg,
      child: child,
    );
  }
}
