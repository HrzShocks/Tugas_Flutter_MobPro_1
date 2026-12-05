import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Token desain Apple Liquid Glass / iOS 26 Modern yang diselaraskan
/// dengan palet Logo #4 (Ocean Sky #0284C7 + Aqua Cyan #06B6D4).
class AppPalette {
  static bool get isDark => AppColors.background.computeLuminance() < 0.5;

  // Kanvas Dasar
  static Color get canvasBg =>
      isDark ? const Color(0xFF050D17) : const Color(0xFFF2F7FC);

  // Permukaan Kaca Translusen (Frosted Liquid Glass)
  static Color get cardSurface => isDark
      ? const Color(0xFF0F243A).withValues(alpha: 0.72)
      : Colors.white.withValues(alpha: 0.78);

  static Color get cardSurfaceAlt => isDark
      ? const Color(0xFF15314D).withValues(alpha: 0.56)
      : const Color(0xFFF0F8FF).withValues(alpha: 0.84);

  static Color get glassOverlayTop => isDark
      ? Colors.white.withValues(alpha: 0.11)
      : Colors.white.withValues(alpha: 0.72);

  static Color get glassRimHighlight => isDark
      ? Colors.white.withValues(alpha: 0.24)
      : Colors.white.withValues(alpha: 0.92);

  // Palet Aksen Terkalibrasi (Selaras Logo #4)
  static const Color oceanDeep = Color(0xFF0369A1);
  static const Color oceanBright = Color(0xFF0284C7);
  static const Color indigo = Color(0xFF0284C7); // Unified primary sky accent
  static const Color violet = Color(0xFF0EA5E9); // Soft atmospheric sky
  static const Color electricBlue = Color(0xFF0EA5E9);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color emerald = Color(0xFF059669);
  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFE11D48);
  static const Color pink = Color(0xFFEC4899);

  // Gradasi Hero & Tombol (Halus & Elegan ala iOS 26)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0369A1), Color(0xFF0284C7), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF047857), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFB45309), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFBE123C), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Border Hairline & Elevation Shadow Tinted
  static Color get subtleBorder => isDark
      ? const Color(0xFF7DD3FC).withValues(alpha: 0.18)
      : const Color(0xFF0284C7).withValues(alpha: 0.14);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: isDark
              ? const Color(0xFF00070F).withValues(alpha: 0.50)
              : const Color(0xFF0369A1).withValues(alpha: 0.08),
          blurRadius: 24,
          spreadRadius: -4,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.25)
              : const Color(0xFF0284C7).withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> glowShadow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: isDark ? 0.34 : 0.22),
          blurRadius: 18,
          spreadRadius: -2,
          offset: const Offset(0, 8),
        ),
      ];

  /// Kanvas Atmosfer Liquid Glass dengan pendar cahaya halus yang membiaskan
  /// permukaan kaca translusen di atasnya.
  static Widget buildAuroraBackground({required Widget child}) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      Color(0xFF050D17),
                      Color(0xFF091B2E),
                      Color(0xFF040B14),
                    ]
                  : const [
                      Color(0xFFEEF6FD),
                      Color(0xFFF7FBFF),
                      Color(0xFFE4F2FC),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Positioned(
          top: -110,
          right: -80,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    electricBlue.withValues(alpha: isDark ? 0.24 : 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 220,
          left: -120,
          child: IgnorePointer(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    cyan.withValues(alpha: isDark ? 0.18 : 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          right: -60,
          child: IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    oceanBright.withValues(alpha: isDark ? 0.16 : 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
