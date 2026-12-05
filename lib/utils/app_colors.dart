import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors — Tema 1: Emerald E-Learning (Duolingo / Ed-Tech Palette)
  static Color primary = const Color(0xFF0D9488); // Emerald Teal
  static Color primaryDark = const Color(0xFF0F766E); // Deep Teal
  static Color primaryLight = const Color(0xFFCCFBF1); // Soft Mint Tint
  static Color secondary = const Color(0xFFEA580C); // Energetic Orange CTA

  // Background & Surface
  static Color background = const Color(0xFFF0FDFA); // Crisp Mint Canvas
  static Color surface = const Color(0xFFFFFFFF); // Pure White Card
  static Color surfaceGlass = const Color(0xE6FFFFFF);

  // Text Colors (High-Contrast Teal-Slate)
  static Color textPrimary = const Color(0xFF134E4A); // Deep Pine Teal
  static Color textSecondary = const Color(0xFF3F6B66); // Muted Teal Slate
  static Color textLight = const Color(0xFF7CA39E); // Soft Sage Mist

  // Semantic Status Colors
  static Color statusBelum = const Color(0xFFE11D48); // Punchy Rose
  static Color statusProses = const Color(0xFFF59E0B); // Sunny Amber
  static Color statusSelesai = const Color(0xFF10B981); // Bright Emerald

  // Priority Colors
  static Color priorityTinggi = const Color(0xFFFCA5A5);
  static Color prioritySedang = const Color(0xFFFCD34D);
  static Color priorityRendah = const Color(0xFF5EEAD4);

  // UI Elements
  static Color border = const Color(0xFF99F6E4);
  static Color divider = const Color(0xFFCCFBF1);
  static Color shadowColor = const Color(0x1F0F766E);

  static void setLightMode() {
    primaryLight = const Color(0xFFCCFBF1);
    background = const Color(0xFFF0FDFA);
    surface = const Color(0xFFFFFFFF);
    surfaceGlass = const Color(0xE6FFFFFF);
    textPrimary = const Color(0xFF134E4A);
    textSecondary = const Color(0xFF3F6B66);
    textLight = const Color(0xFF7CA39E);
    border = const Color(0xFF99F6E4);
    divider = const Color(0xFFCCFBF1);
    shadowColor = const Color(0x1F0F766E);
  }

  static void setDarkMode() {
    primaryLight = const Color(0xFF113834);
    background = const Color(0xFF061E1C); // Deep Forest Teal Night
    surface = const Color(0xFF0B2B28); // Elevated Emerald Dark Card
    surfaceGlass = const Color(0xD90B2B28);
    textPrimary = const Color(0xFFECFEFF);
    textSecondary = const Color(0xFF99D5CE);
    textLight = const Color(0xFF5E9790);
    border = const Color(0xFF174A44);
    divider = const Color(0xFF123B36);
    shadowColor = const Color(0x80020D0C);
  }
}
