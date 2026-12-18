import 'package:shared_preferences/shared_preferences.dart';

/// Layanan untuk mengelola preferensi pengguna dan konfigurasi aplikasi
/// menggunakan teknik penyimpanan Shared Preferences (Key-Value persistence).
class PreferenceService {
  static const String keyDarkMode = 'key_is_dark_mode';
  static const String keyUserName = 'key_user_name';
  static const String keyMonthlyBudget = 'key_monthly_budget';
  static const String keyHideBalance = 'key_hide_balance';
  static const String keyFirstRun = 'key_first_run';

  static final PreferenceService instance = PreferenceService._internal();
  PreferenceService._internal();

  /// Mendapatkan instance SharedPreferences secara asinkron
  Future<SharedPreferences> get _prefs async => await SharedPreferences.getInstance();

  // --- Dark Mode Preference ---
  Future<bool> getIsDarkMode() async {
    final prefs = await _prefs;
    return prefs.getBool(keyDarkMode) ?? false;
  }

  Future<void> setIsDarkMode(bool isDark) async {
    final prefs = await _prefs;
    await prefs.setBool(keyDarkMode, isDark);
  }

  // --- User Name Preference ---
  Future<String> getUserName() async {
    final prefs = await _prefs;
    return prefs.getString(keyUserName) ?? 'Mahasiswa Informatika';
  }

  Future<void> setUserName(String name) async {
    final prefs = await _prefs;
    await prefs.setString(keyUserName, name);
  }

  // --- Monthly Budget Target Preference ---
  Future<double> getMonthlyBudget() async {
    final prefs = await _prefs;
    return prefs.getDouble(keyMonthlyBudget) ?? 3000000.0; // default 3 juta
  }

  Future<void> setMonthlyBudget(double budget) async {
    final prefs = await _prefs;
    await prefs.setDouble(keyMonthlyBudget, budget);
  }

  // --- Hide Balance Preference ---
  Future<bool> getHideBalance() async {
    final prefs = await _prefs;
    return prefs.getBool(keyHideBalance) ?? false;
  }

  Future<void> setHideBalance(bool hide) async {
    final prefs = await _prefs;
    await prefs.setBool(keyHideBalance, hide);
  }

  // --- First Run / Initial Seed Check ---
  Future<bool> isFirstRun() async {
    final prefs = await _prefs;
    final isFirst = prefs.getBool(keyFirstRun) ?? true;
    if (isFirst) {
      await prefs.setBool(keyFirstRun, false);
    }
    return isFirst;
  }

  // --- Reset Preferences ---
  Future<void> clearAll() async {
    final prefs = await _prefs;
    await prefs.clear();
  }
}
