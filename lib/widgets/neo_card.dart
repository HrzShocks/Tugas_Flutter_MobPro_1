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
    this.borderRadius = 20,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.cardSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: accentColor != null
              ? accentColor!.withValues(alpha: AppPalette.isDark ? 0.35 : 0.25)
              : AppPalette.subtleBorder,
          width: 1,
        ),
        boxShadow: AppPalette.cardShadow,
      ),
      child: child,
    );
  }
}
