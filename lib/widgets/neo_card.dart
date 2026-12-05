import 'package:flutter/material.dart';
import '../utils/app_palette.dart';

class NeoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? accentColor;

  const NeoCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final borderTint = accentColor ?? AppPalette.indigo;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: [
            borderTint.withValues(alpha: AppPalette.isDark ? 0.28 : 0.20),
            AppPalette.subtleBorder,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: AppPalette.cardShadow,
      ),
      padding: const EdgeInsets.all(1.2),
      child: Container(
        padding: padding ?? const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppPalette.cardSurface,
          borderRadius: BorderRadius.circular(borderRadius - 1),
          gradient: LinearGradient(
            colors: [
              AppPalette.cardSurface,
              AppPalette.cardSurfaceAlt,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: child,
      ),
    );
  }
}