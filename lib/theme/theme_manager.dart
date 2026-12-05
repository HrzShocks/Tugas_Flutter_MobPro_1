import 'package:flutter/material.dart';
import '../helpers/session_helper.dart';
import '../utils/app_colors.dart';

class ThemeManager {
  static final ValueNotifier<bool> isDarkMode = ValueNotifier(false);

  /// Muat preferensi dark mode tersimpan saat aplikasi pertama kali dijalankan.
  static Future<void> init() async {
    final savedDark = await SessionHelper.isDarkMode();
    applyTheme(savedDark, persist: false);
  }

  /// Terapkan tema terang/gelap dan opsional simpan ke SharedPreferences.
  static void applyTheme(bool dark, {bool persist = true}) {
    if (dark) {
      AppColors.setDarkMode();
    } else {
      AppColors.setLightMode();
    }
    isDarkMode.value = dark;
    if (persist) {
      SessionHelper.setDarkMode(dark);
    }
  }

  static void toggle() {
    applyTheme(!isDarkMode.value);
  }
}
