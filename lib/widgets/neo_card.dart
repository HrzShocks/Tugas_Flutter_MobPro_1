import 'package:flutter/material.dart';
import 'glass_surface.dart';

/// Kartu standar aplikasi TugasKu berbasis material Apple Liquid Glass.
class NeoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? accentColor;
  final bool useBlur;

  const NeoCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 24,
    this.accentColor,
    this.useBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      tintColor: accentColor,
      useBlur: useBlur,
      child: child,
    );
  }
}
