import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors — Selaras dengan Logo #4 (Ocean Sky & Aqua Cyan)
  static Color primary = const Color(0xFF0284C7); // Ocean Sky
  static Color primaryDark = const Color(0xFF0369A1); // Deep Ocean
  static Color primaryLight = const Color(0xFFE0F2FE); // Glacier Sky Tint
  static Color secondary = const Color(0xFF06B6D4); // Aqua Cyan

  // Background & Surface (Cool Neutral Tint untuk Liquid Glass)
  static Color background = const Color(0xFFF2F7FC); // Airy Glacier Canvas
  static Color surface = const Color(0xFFFFFFFF); // Pure Elevated Glass
  static Color surfaceGlass = const Color(0xCCFFFFFF); // 80% Frosted White

  // Text Colors (WCAG AA+ Contrast)
  static Color textPrimary = const Color(0xFF0B1726); // Deep Ink Slate
  static Color textSecondary = const Color(0xFF475A6E); // Muted Ocean Slate
  static Color textLight = const Color(0xFF8396A8); // Soft Mist Gray

  // Semantic Status Colors (Calibrated, tidak terlalu jenuh)
  static Color statusBelum = const Color(0xFFE11D48); // Refined Rose
  static Color statusProses = const Color(0xFFD97706); // Warm Amber
  static Color statusSelesai = const Color(0xFF059669); // Clean Emerald

  // Priority Colors
  static Color priorityTinggi = const Color(0xFFFCA5A5);
  static Color prioritySedang = const Color(0xFFFCD34D);
  static Color priorityRendah = const Color(0xFF7DD3FC);

  // UI Elements
  static Color border = const Color(0xFFD8E6F2);
  static Color divider = const Color(0xFFE6EFF7);
  static Color shadowColor = const Color(0x140369A1);

  static void setLightMode() {
    primaryLight = const Color(0xFFE0F2FE);
    background = const Color(0xFFF2F7FC);
    surface = const Color(0xFFFFFFFF);
    surfaceGlass = const Color(0xCCFFFFFF);
    textPrimary = const Color(0xFF0B1726);
    textSecondary = const Color(0xFF475A6E);
    textLight = const Color(0xFF8396A8);
    border = const Color(0xFFD8E6F2);
    divider = const Color(0xFFE6EFF7);
    shadowColor = const Color(0x140369A1);
  }

  static void setDarkMode() {
    primaryLight = const Color(0xFF0E2942);
    background = const Color(0xFF050D17); // Spatial Obsidian-Ocean
    surface = const Color(0xFF0C1D30); // Elevated Dark Glass Base
    surfaceGlass = const Color(0xB80E2238);
    textPrimary = const Color(0xFFF4F8FC);
    textSecondary = const Color(0xFFA9BDD0);
    textLight = const Color(0xFF6B8196);
    border = const Color(0xFF1E3752);
    divider = const Color(0xFF172C42);
    shadowColor = const Color(0x70000000);
  }
}
