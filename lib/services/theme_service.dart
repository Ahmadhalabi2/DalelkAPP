import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeService extends ChangeNotifier {
  static const _key = 'theme_mode';
  static const _legacyKey = 'dark_mode'; // الإصدار 3: نهاري/ليلي فقط

  ThemeMode _mode;
  ThemeService([this._mode = ThemeMode.system]);

  ThemeMode get themeMode => _mode;

  static ThemeMode read(SharedPreferences prefs) {
    final legacy = prefs.getBool(_legacyKey);
    final fallback = legacy == null
        ? ThemeMode.system
        : (legacy ? ThemeMode.dark : ThemeMode.light);
    return ThemeMode.values.asNameMap()[prefs.getString(_key)] ?? fallback;
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}
