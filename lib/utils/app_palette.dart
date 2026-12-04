import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppPalette {
  static bool get isDark => AppColors.background.computeLuminance() < 0.5;

  // Warna Dasar Biru Laut (Dark & Light Mode)
  static Color get canvasBg =>
      isDark ? const Color(0xFF062C4E) : const Color(0xFFD9F0FF);

  // Permukaan Kartu Biru Laut Berlapis (Terangkat dari Background)
  static Color get cardSurface =>
      isDark ? const Color(0xFF0B3A63) : Colors.white;

  static Color get cardSurfaceAlt =>
      isDark ? const Color(0xFF0F4878) : const Color(0xFFF0F9FF);

  // Palet Aksen Multi-Tone
  static const Color oceanDeep = Color(0xFF0369A1);
  static const Color oceanBright = Color(0xFF0284C7);
  static const Color indigo = Color(0xFF3B82F6);
  static const Color violet = Color(0xFF6366F1);
  static const Color electricBlue = Color(0xFF0EA5E9);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF43F5E);
  static const Color pink = Color(0xFFEC4899);

  // Gradasi Hero Banner & Tombol Utama
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF2563EB), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF0369A1), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Border & Shadow
  static Color get subtleBorder => isDark
      ? const Color(0xFF38BDF8).withValues(alpha: 0.22)
      : const Color(0xFF0284C7).withValues(alpha: 0.16);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: isDark
              ? const Color(0xFF021526).withValues(alpha: 0.45)
              : const Color(0xFF0284C7).withValues(alpha: 0.10),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> glowShadow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: isDark ? 0.38 : 0.28),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  /// Latar Belakang Gradasi Biru Laut + Pendar Cahaya Aqua
  static Widget buildAuroraBackground({required Widget child}) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      Color(0xFF052440),
                      Color(0xFF083963),
                      Color(0xFF041C33),
                    ]
                  : const [
                      Color(0xFFD2EDFF),
                      Color(0xFFE8F6FF),
                      Color(0xFFC4E7FF),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Positioned(
          top: -90,
          right: -70,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  electricBlue.withValues(alpha: isDark ? 0.28 : 0.18),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 150,
          left: -100,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  cyan.withValues(alpha: isDark ? 0.20 : 0.15),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}