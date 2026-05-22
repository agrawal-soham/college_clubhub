import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  static const String _themeKey = 'theme_mode';
  static const String _genderKey = 'theme_gender';
  ThemeMode _themeMode = ThemeMode.dark;
  String _gender = 'male';

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get gender => _gender;
  bool get isMale => _gender == 'male';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    final savedGender = prefs.getString(_genderKey);
    if (saved == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }
    if (savedGender == 'male' || savedGender == 'female') {
      _gender = savedGender!;
    } else {
      _gender = 'male';
    }
  }

  Future<void> setDarkMode(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, isDark ? 'dark' : 'light');
  }

  Future<void> setGender(String rawGender, {bool persist = true}) async {
    final normalized = rawGender.trim().toLowerCase();
    final value = normalized == 'female' ? 'female' : 'male';
    if (_gender == value) {
      return;
    }
    _gender = value;
    notifyListeners();
    if (!persist) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_genderKey, value);
  }
}
