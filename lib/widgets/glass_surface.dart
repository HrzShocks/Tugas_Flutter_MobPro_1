import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils/app_palette.dart';

/// Material Apple Liquid Glass (iOS 26 Modern) dengan:
/// - Translusensi berlapis & sorotan spekular lembut di sisi atas
/// - Border hairline spekular (terang di sudut kiri atas, halus di kanan bawah)
/// - Opsional BackdropFilter blur untuk komponen melayang (dock, hero, dialog)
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
    this.borderRadius = 24,
    this.tintColor,
    this.useBlur = false,
    this.blurSigma = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppPalette.isDark;
    final accent = tintColor;

    final innerSurface = Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        gradient: LinearGradient(
          colors: [
            accent != null
                ? Color.alphaBlend(
                    accent.withValues(alpha: isDark ? 0.10 : 0.05),
                    AppPalette.cardSurface,
                  )
                : AppPalette.cardSurface,
            AppPalette.cardSurfaceAlt,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: child,
    );

    final framedGlass = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: [
            AppPalette.glassRimHighlight,
            accent != null
                ? accent.withValues(alpha: isDark ? 0.30 : 0.22)
                : AppPalette.subtleBorder,
            AppPalette.subtleBorder,
          ],
          stops: const [0.0, 0.45, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: AppPalette.cardShadow,
      ),
      padding: const EdgeInsets.all(1.1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Stack(
          children: [
            if (useBlur)
              BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: innerSurface,
              )
            else
              innerSurface,
            // Specular highlight strip halus di bibir atas kaca
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 18,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppPalette.glassOverlayTop,
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return framedGlass;
  }
}
