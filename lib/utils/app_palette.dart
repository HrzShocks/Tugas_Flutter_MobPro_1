import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Token desain Playful Gamified Ed-Tech + Emerald E-Learning
/// (Teal #0D9488, Mint #2DD4BF, CTA Oranye #EA580C, Bg #F0FDFA).
class AppPalette {
  static bool get isDark => AppColors.background.computeLuminance() < 0.5;

  // Kanvas Dasar
  static Color get canvasBg =>
      isDark ? const Color(0xFF061E1C) : const Color(0xFFF0FDFA);

  // Permukaan Kartu 3D Tactile (Solid bersih agar kontras tinggi)
  static Color get cardSurface =>
      isDark ? const Color(0xFF0B2B28) : Colors.white;

  static Color get cardSurfaceAlt =>
      isDark ? const Color(0xFF113834) : const Color(0xFFF5FFFD);

  static Color get glassOverlayTop => isDark
      ? Colors.white.withValues(alpha: 0.05)
      : Colors.white.withValues(alpha: 0.45);

  static Color get glassRimHighlight => isDark
      ? const Color(0xFF2DD4BF).withValues(alpha: 0.28)
      : const Color(0xFF99F6E4);

  // Palet Aksen Emerald E-Learning
  static const Color oceanDeep = Color(0xFF0F766E);
  static const Color oceanBright = Color(0xFF0D9488);
  static const Color indigo = Color(0xFF0D9488); // Primary Emerald Teal
  static const Color violet = Color(0xFF2DD4BF); // Bright Mint
  static const Color electricBlue = Color(0xFF14B8A6);
  static const Color cyan = Color(0xFF2DD4BF); // Mint Highlight
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFEA580C); // Energetic Orange CTA
  static const Color rose = Color(0xFFE11D48);
  static const Color pink = Color(0xFFF97316);

  // Gradasi Hero & Tombol Ceria
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient ctaOrangeGradient = LinearGradient(
    colors: [Color(0xFFEA580C), Color(0xFFF97316)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF0D9488), Color(0xFF2DD4BF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFBE123C), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Border & 3D Tactile Bottom Lip
  static Color get subtleBorder =>
      isDark ? const Color(0xFF174A44) : const Color(0xFFB5F0E6);

  static Color lipColorFor(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    return hsl
        .withLightness((hsl.lightness - (isDark ? 0.14 : 0.18)).clamp(0.05, 0.9))
        .toColor();
  }

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: isDark
              ? const Color(0xFF020D0C).withValues(alpha: 0.55)
              : const Color(0xFF0F766E).withValues(alpha: 0.08),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> glowShadow(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: isDark ? 0.32 : 0.22),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ];

  /// Latar Belakang Playful Mint Canvas dengan polkadot/lingkaran geometris lembut
  static Widget buildAuroraBackground({required Widget child}) {
    return Stack(
      children: [
        Container(
          color: canvasBg,
        ),
        Positioned(
          top: -85,
          right: -65,
          child: IgnorePointer(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cyan.withValues(alpha: isDark ? 0.10 : 0.16),
              ),
            ),
          ),
        ),
        Positioned(
          top: 230,
          left: -95,
          child: IgnorePointer(
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: amber.withValues(alpha: isDark ? 0.08 : 0.08),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          right: -50,
          child: IgnorePointer(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: oceanBright.withValues(alpha: isDark ? 0.12 : 0.10),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
