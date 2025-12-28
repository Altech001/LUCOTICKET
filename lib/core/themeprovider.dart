import 'package:flutter/material.dart';
import 'package:lucoticket/themes/dark_mode.dart';
import 'package:lucoticket/themes/light_mode.dart';

class ThemeProvider with ChangeNotifier {
  ThemeData _themeData;
  bool _isDarkMode;

  ThemeProvider({bool isDarkMode = false})
    : _isDarkMode = isDarkMode,
      _themeData = isDarkMode ? darkMode : lightMode;

  ThemeData get themeData => _themeData;
  bool get isDarkMode => _isDarkMode;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    _themeData = _isDarkMode ? darkMode : lightMode;
    notifyListeners();
  }
}
