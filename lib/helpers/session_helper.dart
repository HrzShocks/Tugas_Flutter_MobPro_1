import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan sesi pengguna, status onboarding, dan preferensi tema secara lokal.
class SessionHelper {
  static const String _keyUid = 'user_uid';
  static const String _keyRole = 'user_role';
  static const String _keyName = 'user_name';
  static const String _keyEmail = 'user_email';
  static const String _keyOnboardingSeen = 'onboarding_seen';
  static const String _keyDarkMode = 'is_dark_mode';

  static Future<void> saveSession({
    required String uid,
    required String role,
    required String namaLengkap,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUid, uid);
    await prefs.setString(_keyRole, role.toLowerCase());
    await prefs.setString(_keyName, namaLengkap);
    await prefs.setString(_keyEmail, email);
    await prefs.setBool(_keyOnboardingSeen, true);
  }

  static Future<String?> getUid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUid);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  static Future<String?> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyName);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUid);
    await prefs.remove(_keyRole);
    await prefs.remove(_keyName);
    await prefs.remove(_keyEmail);
  }

  static Future<void> setOnboardingSeen(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingSeen, seen);
  }

  static Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingSeen) ?? false;
  }

  static Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkMode, isDark);
  }

  static Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDarkMode) ?? false;
  }
}
