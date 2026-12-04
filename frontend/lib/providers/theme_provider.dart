// Stores and exposes the selected light or dark app theme mode.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the active color mode and persists it across app restarts.
class ThemeProvider extends ChangeNotifier {
  // Saved in secure storage so the user keeps the same mode after closing the app.
  static const _themeModeKey = 'theme_mode';
  static const _lightModeValue = 'light';
  static const _darkModeValue = 'dark';

  final FlutterSecureStorage _storage;

  ThemeMode _themeMode = ThemeMode.dark;

  ThemeProvider({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage() {
    _loadThemeMode();
  }

  /// Selected mode bound to `MaterialApp.themeMode`.
  ThemeMode get themeMode => _themeMode;

  /// Whether the profile theme switch is currently enabled.
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Flips between light and dark mode from the profile switch.
  Future<void> toggleTheme() async {
    await setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  /// Applies and persists [mode], notifying listeners only when it changes.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) {
      return;
    }

    // Updating this value rebuilds MaterialApp and all widgets that read Theme.of(context).
    _themeMode = mode;
    notifyListeners();

    await _storage.write(
      key: _themeModeKey,
      value: mode == ThemeMode.dark ? _darkModeValue : _lightModeValue,
    );
  }

  /// Restores the saved selection, falling back to the original dark theme.
  Future<void> _loadThemeMode() async {
    final savedThemeMode = await _storage.read(key: _themeModeKey);

    // Default to dark mode to preserve the app's original appearance.
    if (savedThemeMode == _lightModeValue) {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }

    notifyListeners();
  }
}
