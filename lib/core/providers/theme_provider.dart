import 'package:flutter/material.dart';

enum AppThemeType {
  blue, // Original blue theme
  navy, // Professional navy theme
}

class ThemeProvider extends ChangeNotifier {
  AppThemeType _themeType = AppThemeType.navy;
  ThemeMode _themeMode = ThemeMode.system;

  AppThemeType get themeType => _themeType;
  ThemeMode get themeMode => _themeMode;

  void setThemeType(AppThemeType type) {
    _themeType = type;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  Color get primaryColor {
    switch (_themeType) {
      case AppThemeType.blue:
        return const Color(0xFF2563EB);
      case AppThemeType.navy:
        return const Color(0xFF1E3A8A);
    }
  }

  Color get secondaryColor {
    return const Color(0xFF3B82F6);
  }
}
