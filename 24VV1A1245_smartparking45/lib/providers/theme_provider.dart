import 'package:flutter/material.dart';
import '../app/theme.dart';

/// Holds the user's dynamic theme choices: light/dark mode and which
/// brand color preset the Material 3 scheme is generated from.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;
  int _presetIndex = 0;

  ThemeMode get mode => _mode;

  bool get isDark => _mode == ThemeMode.dark;

  int get presetIndex => _presetIndex;

  ThemePreset get preset => AppTheme.presets[_presetIndex];

  Color get seedColor => preset.color;

  void setMode(ThemeMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  void toggleDark(bool enabled) {
    setMode(enabled ? ThemeMode.dark : ThemeMode.light);
  }

  void setPreset(int index) {
    if (index < 0 || index >= AppTheme.presets.length || _presetIndex == index) {
      return;
    }
    _presetIndex = index;
    notifyListeners();
  }
}
