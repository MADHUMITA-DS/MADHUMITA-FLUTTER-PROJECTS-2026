import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class SettingsProvider extends ChangeNotifier {
  bool _darkMode = false;
  bool _notificationsEnabled = true;

  bool get darkMode => _darkMode;
  bool get notificationsEnabled => _notificationsEnabled;

  Future<void> init() async {
    _darkMode = await StorageService.isDarkMode();
    _notificationsEnabled = await StorageService.notificationsEnabled();
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _darkMode = !_darkMode;
    await StorageService.setDarkMode(_darkMode);
    notifyListeners();
  }

  Future<void> toggleNotifications() async {
    _notificationsEnabled = !_notificationsEnabled;
    await StorageService.setNotifications(_notificationsEnabled);
    notifyListeners();
  }
}
