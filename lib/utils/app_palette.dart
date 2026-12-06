import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppPalette {
  static const Color _seed = Color(0xFF2563EB);

  static bool get isDark => AppColors.background.computeLuminance() < 0.5;

  static ColorScheme get m3Scheme => ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: isDark ? Brightness.dark : Brightness.light,
      );

  // Material 3 Tonal Surface Ladder
  static Color get canvasBg => m3Scheme.surface;
  static Color get cardSurface => m3Scheme.surfaceContainerLow;
  static Color get cardSurfaceAlt => m3Scheme.surfaceContainer;

  // Palet Aksen Material 3
  static const Color royalBlue = _seed;
  static const Color oceanDeep = Color(0xFF1D4ED8);
  static const Color oceanBright = _seed;
  static const Color indigo = _seed;
  static const Color violet = Color(0xFF4F46E5);
  static const Color electricBlue = _seed;
  static const Color cyan = Color(0xFF0284C7);
  static const Color emerald = Color(0xFF059669);
  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFE11D48);
  static const Color pink = Color(0xFFDB2777);

  // Solid M3 Containers (kompatibel dengan signature LinearGradient)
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

  // Material 3 Outline Variant & Zero-Shadow Tonal Elevation
  static Color get subtleBorder => m3Scheme.outlineVariant;
  static List<BoxShadow> get cardShadow => const [];
  static List<BoxShadow> glowShadow(Color color) => const [];

  /// Latar Belakang Material 3 Surface Polos
  static Widget buildAuroraBackground({required Widget child}) {
    return Container(
      color: canvasBg,
      child: child,
    );
  }
}
