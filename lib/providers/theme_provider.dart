import 'package:flutter/material.dart';
import '../services/preference_service.dart';

class ThemeProvider extends ChangeNotifier {
  final PreferenceService _prefService = PreferenceService.instance;

  ThemeMode _themeMode = ThemeMode.light;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isInitialized => _isInitialized;

  ThemeProvider() {
    _loadThemePreference();
  }

  /// Membaca tema tersimpan dari Shared Preferences secara asinkron
  Future<void> _loadThemePreference() async {
    final isDark = await _prefService.getIsDarkMode();
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _isInitialized = true;
    notifyListeners();
  }

  /// Mengubah mode tema dan menyimpan perubahan ke Shared Preferences
  Future<void> toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    await _prefService.setIsDarkMode(isDark);
  }
}
