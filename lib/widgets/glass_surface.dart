import 'package:flutter/material.dart';
import '../utils/app_palette.dart';

/// Kartu 3D Tactile bergaya Playful Gamified Ed-Tech (ala Duolingo):
/// Border tegas ber-tint dengan kedalaman bibir bawah 4px (*3D chunky depth*).
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? tintColor;
  final bool useBlur;
  final double blurSigma;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.tintColor,
    this.useBlur = false,
    this.blurSigma = 18,
  });

  @override
  Widget build(BuildContext context) {
    final accent = tintColor ?? AppPalette.oceanBright;
    final borderColor = tintColor != null
        ? accent.withValues(alpha: AppPalette.isDark ? 0.45 : 0.35)
        : AppPalette.subtleBorder;
    final lipColor = tintColor != null
        ? accent.withValues(alpha: AppPalette.isDark ? 0.60 : 0.32)
        : (AppPalette.isDark
            ? const Color(0xFF041412)
            : const Color(0xFF99E6DA));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: lipColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: AppPalette.cardShadow,
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: padding ?? const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppPalette.cardSurface,
          borderRadius: BorderRadius.circular(borderRadius - 1),
          border: Border.all(color: borderColor, width: 1.6),
        ),
        child: child,
      ),
    );
  }
}
